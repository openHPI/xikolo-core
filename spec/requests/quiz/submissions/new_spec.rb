# frozen_string_literal: true

require 'spec_helper'

describe 'Quiz: Submissions: New', type: :request do
  subject(:new_submission) do
    get "/learn/the_course/items/#{item.id}/quiz_submission/new"
  end

  let(:permissions) { ['course.content.access.available'] }
  let(:user) { create(:'account_service/user') }
  let(:user_id) { user.id }
  let(:course_context) { create(:'account_service/context') }
  let(:course) do
    create(:course, :active, course_code: 'the_course', title: 'Automated Quiz Submissions 101', context_id: course_context.id)
  end
  let(:section) { create(:section, course:, published: true) }
  let(:item) { create(:item, section:, content: quiz, exercise_type: 'main', submission_deadline:) }
  let!(:enrollment) { create(:enrollment, course:, user_id:) }

  let(:quiz) { create(:'quiz_service/quiz') }
  let(:submissions) { quiz.submissions.where(course_id: course.id, user_id:) }
  let(:submission_deadline) { 1.hour.from_now }

  let(:page) { Capybara.string(response.body) }

  before do
    role = create(:'account_service/role', permissions:)
    create(:'account_service/grant', principal: user, role:, context: course_context)
    sign_in(user:)
  end

  it 'starts a quiz, displays its question, and records the visit' do
    create(:'quiz_service/free_text_question', quiz:, text: 'What is the answer?')

    expect { new_submission }.to change(submissions, :count).from(0).to(1)

    expect(response).to be_successful
    expect(page).to have_text 'What is the answer?'
    expect(page).to have_button 'Send my final answers'
    expect(page).to have_css('nav[aria-label="Course actions"] button[type="submit"][form="quiz_form"]', text: 'Send my final answers')
    expect(page).to have_no_text 'There is still an active quiz running.'
    expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be true
  end

  context 'when the learner already has an active quiz submission' do
    before do
      create(:'quiz_service/quiz_submission', quiz:, user:, course_id: course.id, created_at: 20.minutes.ago)
    end

    it 'resumes the existing quiz and records the visit' do
      expect { new_submission }.not_to change(submissions, :count)

      expect(response).to be_successful
      expect(page).to have_text 'There is still an active quiz running.'
      expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be true
    end
  end

  it 'hands in the saved answers when resuming an expired attempt' do
    quiz_question = create(:'quiz_service/free_text_question', quiz:)
    attempt = create(:'quiz_service/quiz_submission', quiz:, user:, course_id: course.id, created_at: 2.hours.ago)
    answer = create(:'quiz_service/free_text_answer', question: quiz_question, text: 'blue', correct: true)
    attempt.snapshot!({quiz_question.id => {answer.id => 'blue'}})

    new_submission

    expect(response).to redirect_to(course_item_quiz_submission_url(id: short_uuid(attempt.id)))
    expect(attempt.reload).to have_attributes(submitted?: true, points: quiz_question.points)
  end

  context 'when the deadline has passed' do
    let(:submission_deadline) { 1.hour.ago }

    it 'redirects to the item without starting the quiz or recording a visit' do
      expect { new_submission }.not_to change(submissions, :count)

      expect(response).to redirect_to "/learn/the_course/items/#{short_uuid(item.id)}"
      expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be false
    end

    context 'when the learner has a reactivated deadline' do
      before do
        create(:'account_service/feature', name: 'course.reactivated', owner: user, context: course_context)
        enrollment.update!(forced_submission_date: 1.hour.from_now)
      end

      it 'starts the quiz' do
        expect { new_submission }.to change(submissions, :count).from(0).to(1)

        expect(response).to be_successful
      end
    end
  end

  context 'when the item belongs to another course branch' do
    before do
      fork = create(:'course_service/fork', section:, course:)
      create(:'account_service/membership', user:, group_id: fork.branches.first.group_id)
      item.node.move_to_child_of(fork.branches.second.node)
    end

    it 'redirects to course resume before creating a submission' do
      expect { new_submission }.not_to change(submissions, :count)

      expect(response).to redirect_to course_resume_path(course.id)
    end
  end

  context 'when the item belongs to another course' do
    let(:section) { create(:section, published: true) }

    it 'rejects the request before creating a submission' do
      expect { new_submission }.to raise_error(Status::NotFound)
      expect(quiz.submissions).to be_empty
    end
  end

  context 'when the learner has used their only attempt' do
    before do
      create(:'quiz_service/quiz_submission', :submitted, quiz:, user:, course_id: course.id)
    end

    it 'redirects to the item without starting another attempt or recording a visit' do
      expect { new_submission }.not_to change(submissions, :count)

      expect(response).to redirect_to "/learn/the_course/items/#{short_uuid(item.id)}"
      expect(CourseService::Visit.exists?(user_id:, item_id: item.id)).to be false
    end
  end
end
