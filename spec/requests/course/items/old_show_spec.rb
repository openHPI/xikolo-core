# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Items: Show', type: :request do
  subject(:show_item) { get "/learn/example/items/#{item.id}" }

  let(:user) { create(:'account_service/user') }
  let(:user_id) { user.id }
  let(:course) { create(:course, course_code: 'example') }
  let(:section) { create(:section, course:, published: true) }
  let(:richtext) { create(:richtext, course:) }
  let(:item) { create(:item, section:, content: richtext, title: 'The Richtext Item') }

  context 'for authenticated users' do
    let(:permissions) { %w[course.content.access.available] }

    before do
      sign_in(user:)
      role = create(:'account_service/role', permissions:)
      create(:'account_service/grant', principal: user, role:)
    end

    context 'with an item prerequisite' do
      let(:required_item) { create(:item, content_type: 'CourseService::Richtext') }

      before { item.update!(required_item_ids: [required_item.id]) }

      it 'interrupts with the requirements page' do
        show_item
        expect(response.body).to include 'Requirements not met'
        expect(response.body).to include required_item.title
      end

      it 'does not create a visit' do
        show_item
        expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be false
      end

      context '(requirement fulfilled)' do
        before do
          create(:visit, item: required_item, user_id:)
        end

        it 'shows the item' do
          show_item
          expect(response.body).to include item.title
          expect(response.body).not_to include 'Requirements not met'
        end

        it 'creates a visit' do
          show_item
          expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be true
        end
      end

      context 'for graded quizzes' do
        let(:quiz) { create(:'quiz_service/quiz') }
        let(:item) { create(:item, section:, content: quiz, exercise_type: 'main', title: 'The exam') }

        context 'when enrolled and there are prerequisites' do
          before { create(:enrollment, course:, user_id:) }

          it 'interrupts with the requirements page' do
            show_item
            expect(response.body).to include 'The exam'
            expect(response.body).to include 'Requirements not met'
          end

          it 'does not show an enrollment notice' do
            show_item
            expect(response.body).to include 'The exam'
            expect(response.body).not_to include 'You are not enrolled. Please enroll to see this quiz.'
          end
        end
      end
    end
  end
end
