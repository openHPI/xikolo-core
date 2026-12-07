# frozen_string_literal: true

require 'spec_helper'

describe 'Course: Items: Destroy', type: :request do
  subject(:action) do
    delete("/learn/#{course.course_code}/sections/#{section.id}/items/#{item.id}")
  end

  let(:course) { create(:course, course_code: 'example') }
  let(:section) { create(:section, course:) }
  let(:item) { create(:item, section:) }

  context 'for anonymous user' do
    it 'redirects to login page' do
      action
      expect(response).to redirect_to 'http://www.example.com/sessions/new'
    end
  end

  context 'for a logged in user' do
    let(:user) { create(:'account_service/user') }

    before do
      sign_in(user:)
    end

    it 'is forbidden without proper permissions' do
      action
      expect(response).to redirect_to root_url
      expect(request.flash['error'].first).to eq 'You do not have sufficient permissions for this action.'
    end

    context 'with permissions' do
      before do
        role = create(:'account_service/role', permissions: %w[course.content.access course.content.edit])
        create(:'account_service/grant', principal: user, role:)
      end

      it 'removes visits and results for the item' do
        create(:'course_service/visit', item:)
        create(:'course_service/result', item:)

        expect { action }
          .to change { CourseService::Visit.exists?(item_id: item.id) }.from(true).to(false)
          .and change { CourseService::Result.exists?(item_id: item.id) }.from(true).to(false)
      end

      shared_examples 'a monolithized content item' do |content_class|
        it 'redirects to the edit page' do
          expect(action).to redirect_to course_sections_path
        end

        it 'destroys the related content record' do
          content_id = item.content_id
          expect { action }.to change { content_class.exists?(content_id) }.from(true).to(false)
        end

        it 'deletes the item' do
          expect { action }.to change { CourseService::Item.exists?(item.id) }.from(true).to(false)
        end
      end

      context 'with a Lti::Exercise as item content' do
        let(:item) { create(:item, :lti_exercise, section:) }

        it_behaves_like 'a monolithized content item', Lti::Exercise
      end

      context 'with a Video::Video as item content' do
        let(:item) { create(:item, section:, content: video) }
        let(:video) { create(:video) }

        it_behaves_like 'a monolithized content item', Video::Video
      end

      context 'with a CourseService::Richtext as item content' do
        let(:richtext) { create(:richtext, course_id: course.id) }
        let(:item) { create(:item, section:, content: richtext) }

        it_behaves_like 'a monolithized content item', CourseService::Richtext
      end

      context 'with a quiz as item content' do
        let(:quiz) { create(:'quiz_service/quiz') }
        let(:item) { create(:item, section:, content: quiz, exercise_type: 'selftest') }

        it 'redirects to the course sections with the quiz deletion notice' do
          action

          expect(response).to redirect_to course_sections_path
          expect(response).to have_http_status(:see_other)
          expect(flash[:notice]).to include 'Quiz deleted.'
        end

        it 'deletes the item, quiz, and quiz submission' do
          item_id = item.id
          submission = create(:'quiz_service/quiz_submission', quiz:)

          expect { action }
            .to change { CourseService::Item.exists?(item_id) }.from(true).to(false)
            .and change { QuizService::Quiz.exists?(quiz.id) }.from(true).to(false)
            .and change { QuizService::QuizSubmission.exists?(submission.id) }.from(true).to(false)
        end
      end
    end
  end
end
