# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Update', type: :request do
  before do
    create(:'course_service/cluster', id: 'category')
    create(:'course_service/cluster', id: 'topic')
  end

  let(:api) { restify_with_headers(course_service.root_url).get.value! }
  let!(:course) { create(:'course_service/course', initial_params) }
  let(:initial_params) { {classifiers: {category: %w[databases pro-track]}} }
  let(:classifiers) do
    {
      category: ['Internet Technology 2', 'Beginner', 'Cat3', 'Cat4'],
    }
  end

  let(:action) do
    api.rel(:course).patch({
      title: 'new course title',
      classifiers:,
      invite_only: true,
    }, params: {id: course.id}).value!
  end

  context 'course' do
    subject { course.reload }

    before { action }

    its(:title) { is_expected.to eq 'new course title' }
    its(:classifiers) { is_expected.to have(4).items }
    its(:invite_only) { is_expected.to be true }
  end

  context 'with multiple classifier clusters' do
    subject(:course_classifiers) { action; course.reload.classifiers }

    let(:classifiers) do
      {
        category: %w[a b],
        topic: ['c'],
      }
    end

    it 'adds new classifiers and removes old classifiers' do
      expect { action }.to change { course.reload.classifiers.size }.from(2).to(3)
    end

    it 'has correct classifiers' do
      expect(course_classifiers.map(&:cluster_id).uniq).to match_array %w[category topic]
      expect(course_classifiers.select {|c| c.cluster_id == 'category' }.pluck(:title, :position)).to contain_exactly(['a', 1], ['b', 2])
      expect(course_classifiers.select {|c| c.cluster_id == 'topic' }.pluck(:title, :position)).to contain_exactly(['c', 1])
    end
  end

  context 'with an empty list of classifiers' do
    let(:classifiers) { {} }

    it 'removes all classifiers' do
      expect { action }.to change { course.reload.classifiers.size }.from(2).to(0)
    end
  end

  context 'for richtext with valid uploads' do
    let!(:course) { create(:'course_service/course', initial_params) }
    let(:initial_params) { {id: '4290e188-6063-4721-95ea-c2b35bc95e86'} }
    let(:action) do
      api.rel(:course).patch({description: text}, params: {id: course.id}).value!
    end
    let(:text) { 'upload://b5f99337-224f-40f5-aa82-44ee8b272579/company1.jpg' }

    it 'stores the upload and update course' do
      stub_request(
        :head,
        "#{test_s3_host}/xikolo-uploads/" \
        'uploads/b5f99337-224f-40f5-aa82-44ee8b272579/company1.jpg'
      ).and_return(
        status: 200,
        headers: {
          'X-Amz-Meta-Xikolo-Purpose' => 'course_course_description',
          'X-Amz-Meta-Xikolo-State' => 'accepted',
        }
      )
      store_regex = %r{#{test_s3_host}/xikolo-public
                       /courses/21BHFCPYoUuzziqRhNss7k
                       /rtfiles/[0-9a-zA-Z]+/company1.jpg}x
      stub_request(:head, store_regex).and_return(status: 404)
      stub_request(:put, store_regex).and_return(status: 200, body: '<xml></xml>')
      expect { action; course.reload }.to change(course, :description)
        .from('Some course ...')
      expect(course.description).to include 's3://xikolo-public/course'
    end

    it 'rejects invalid upload and does not updates course' do
      stub_request(
        :head,
        "#{test_s3_host}/xikolo-uploads/" \
        'uploads/b5f99337-224f-40f5-aa82-44ee8b272579/company1.jpg'
      ).and_return(
        status: 200,
        headers: {
          'X-Amz-Meta-Xikolo-Purpose' => 'course_course_description',
          'X-Amz-Meta-Xikolo-State' => 'rejected',
        }
      )

      expect { action }.to raise_error(Restify::ClientError) do |error|
        expect(error.status).to eq :unprocessable_content
        expect(error.errors).to eq \
          'description' => ['rtfile_rejected']
      end
    end

    it 'rejects upload on storage errors' do
      stub_request(
        :head,
        "#{test_s3_host}/xikolo-uploads/" \
        'uploads/b5f99337-224f-40f5-aa82-44ee8b272579/company1.jpg'
      ).and_return(
        status: 200,
        headers: {
          'X-Amz-Meta-Xikolo-Purpose' => 'course_course_description',
          'X-Amz-Meta-Xikolo-State' => 'accepted',
        }
      )
      store_regex = %r{#{test_s3_host}/xikolo-public
                       /courses/21BHFCPYoUuzziqRhNss7k
                       /rtfiles/[0-9a-zA-Z]+/company1.jpg}x
      stub_request(:head, store_regex).and_return(status: 404)
      stub_request(:put, store_regex).and_return(status: 503)

      expect { action }.to raise_error(Restify::ClientError) do |error|
        expect(error.status).to eq :unprocessable_content
        expect(error.errors).to eq \
          'description' => ['rtfile_error']
      end
    end
  end

  context '(course visitor grants)' do
    let(:initial_params) { super().merge(published: false) }
    let(:visitor_role) { AccountService::Role.resolve('course.visitor') }
    let(:visitor_grants) { AccountService::Grant.where(context_id: course.context_id, role: visitor_role) }
    let(:all_users) { AccountService::Group.all_users }

    def grant_visitor_access(group)
      create(:'account_service/grant', principal: group, role: visitor_role, context_id: course.context_id)
    end

    context 'when keeping the course unpublished' do
      it 'does not grant visitor access' do
        expect { action }.not_to change(visitor_grants, :count).from(0)
      end

      it 'revokes existing visitor access' do
        grant_visitor_access(all_users)

        expect { action }.to change(visitor_grants, :count).from(1).to(0)
      end
    end

    context 'when publishing the course' do
      let(:data) { {published: true, start_date: 2.days.from_now, end_date: 10.days.from_now} }
      let(:action) { api.rel(:course).patch(data, params: {id: course.id}).value! }

      it 'publishes the course and grants visitor access to all users' do
        expect { action }.to change { course.reload.published }.from(false).to(true)
        expect(visitor_grants.sole.principal).to eq(all_users)
      end

      it 'keeps the existing grant for all users' do
        grant = grant_visitor_access(all_users)

        action

        expect(visitor_grants.sole).to eq(grant)
      end

      it 'revokes obsolete grants and keeps the grant for all users' do
        grant = grant_visitor_access(all_users)
        grant_visitor_access(create(:'account_service/group'))

        action

        expect(visitor_grants.sole).to eq(grant)
      end

      context 'when publishing fails validation' do
        let(:data) { super().merge(title: '') }

        it 'keeps the existing grants' do
          grant = grant_visitor_access(create(:'account_service/group'))

          expect { action }.to raise_error(Restify::UnprocessableEntity)
          expect(visitor_grants.sole).to eq(grant)
        end
      end

      context 'when the course is restricted to a group' do
        let(:group) { create(:'account_service/group') }
        let(:data) { super().merge(groups: [group.name]) }

        it 'grants visitor access to the group' do
          action

          expect(visitor_grants.sole.principal).to eq(group)
        end

        it 'keeps the group grant and revokes the grant for all users' do
          grant = grant_visitor_access(group)
          grant_visitor_access(all_users)

          action

          expect(visitor_grants.sole).to eq(grant)
        end
      end
    end
  end

  context 'with group restrictions' do
    subject(:patch) do
      api.rel(:course).patch({
        groups: ['group.b', 'group.c'],
      }, params: {id: course.id}).value!
    end

    let!(:course) { create(:'course_service/course', groups: ['group.a'], published: false) }

    it do
      expect { patch }
        .to change { course.reload.groups }
        .from(['group.a'])
        .to(['group.b', 'group.c'])
    end
  end
end
