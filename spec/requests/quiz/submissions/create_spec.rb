# frozen_string_literal: true

require 'spec_helper'

describe 'Quiz: Submissions: Create', type: :request do
  subject(:create_submission) do
    post "/learn/the_course/items/#{item.id}/quiz_submission",
      params:
  end

  let(:user) { create(:'account_service/user') }
  let(:user_id) { user.id }
  let(:request_context_id) { course.context_id }
  let(:course_context) { create(:'account_service/context') }
  let!(:course) { create(:course, :active, course_code: 'the_course', context_id: course_context.id) }
  let(:section) { create(:section, course:, published: true) }
  let(:item) { create(:item, section:, content: quiz, exercise_type: 'main') }
  let(:short_item_id) { UUID4.new(item.id).to_s(format: :base62) }
  let(:allowed_attempts) { 1 }
  let(:unlimited_time) { false }
  let(:unlimited_attempts) { false }
  let(:quiz) do
    create(:'quiz_service/quiz',
      allowed_attempts: allowed_attempts,
      unlimited_time: unlimited_time,
      unlimited_attempts: unlimited_attempts)
  end
  let(:short_submission_id) { UUID4.new(submission.id).to_s(format: :base62) }
  let(:submission_created_at) { 30.minutes.ago }
  let(:submission) do
    create(:'quiz_service/quiz_submission',
      quiz:,
      user_id: user.id,
      course_id: course.id,
      created_at: submission_created_at,
      quiz_submission_time: nil)
  end
  let(:question) { create(:'quiz_service/multiple_choice_question', quiz:, points: 5) }
  let(:answer) { create(:'quiz_service/answer', question:, correct: true) }

  let(:params) do
    {
      quiz_id: quiz.id,
      quiz_submission_id: submission.id,
      submission: {question.id => answer.id},
    }.compact
  end
  let(:permissions) { %w[course.content.access.available] }

  before do
    role = create(:'account_service/role', permissions:)
    create(:'account_service/grant', principal: user, role:, context: course_context)
    sign_in(user:)

    create(:enrollment, course:, user_id:)
  end

  it 'refuses to hand in another learner’s attempt' do
    submission.update!(user: create(:'account_service/user'))

    create_submission

    expect(submission.reload.submitted?).to be false
    expect(flash[:error].first).to eq('Your quiz solution has not been submitted correctly.')
  end

  it 'keeps the original answers when the learner submits again' do
    wrong_answer = create(:'quiz_service/answer', question:, correct: false)
    submission.update_submission!(answers: {question.id => wrong_answer.id}, finalize: true)

    create_submission

    expect(submission.reload.points).to eq(0)
    expect(submission.quiz_submission_questions.first.quiz_submission_answers.pluck(:quiz_answer_id)).to eq([wrong_answer.id])
  end

  it 'keeps a granted attempt available when the learner resubmits' do
    QuizService::AdditionalQuizAttempt.create!(quiz_id: quiz.id, user_id:, count: 1)
    submission.update_submission!(finalize: true)

    create_submission

    expect(response).to redirect_to course_item_url(id: short_item_id)
  end

  context 'without a quiz for the submission (missing content resource)' do
    let(:params) { super().merge(quiz_id: nil) }

    it 'does not update the submission' do
      create_submission
      expect(submission.reload.submitted?).to be false
    end

    it 'redirects to the quiz item and notifies about failed submission' do
      create_submission
      expect(response).to redirect_to course_item_url(id: short_item_id)
      expect(flash[:error].first).to eq 'Your quiz solution has not been submitted correctly.'
    end
  end

  context 'for a quiz with time limit' do
    context 'submitting within the time limit' do
      it 'updates the submission with selected answers' do
        create_submission
        expect(submission.reload).to have_attributes(submitted?: true, points: 5)
      end

      it 'redirects to and confirms successful submission' do
        create_submission
        expect(response).to redirect_to course_item_quiz_submission_url(
          id: short_submission_id,
          highest_score: false
        )
        expect(flash[:success].first).to eq 'Your quiz solution has been submitted successfully.'
      end

      context 'when an answer refers to an unknown question' do
        let(:params) { super().merge(submission: {SecureRandom.uuid => answer.id}) }

        it 'finalizes the attempt without saving invalid answers' do
          create_submission

          expect(submission.reload).to have_attributes(submitted?: true, points: 0)
          expect(submission.quiz_submission_questions).to be_empty
        end
      end

      context 'with further attempts' do
        let(:allowed_attempts) { 2 }

        it 'updates the submission with selected answers' do
          create_submission
          expect(submission.reload).to have_attributes(submitted?: true, points: 5)
        end

        it 'redirects to the quiz item and confirms successful submission' do
          create_submission
          expect(response).to redirect_to course_item_url(id: short_item_id)
          expect(flash[:success].first).to eq 'Your quiz solution has been submitted successfully.'
        end
      end

      context 'last attempt' do
        let(:allowed_attempts) { 2 }

        before do
          create(:'quiz_service/quiz_submission', :submitted, quiz:, user:)
        end

        it 'updates the submission with selected answers' do
          create_submission
          expect(submission.reload).to have_attributes(submitted?: true, points: 5)
        end

        it 'redirects to the submission and notifies about missing answers' do
          create_submission
          expect(response).to redirect_to course_item_quiz_submission_url(
            id: short_submission_id,
            highest_score: false
          )
          expect(flash[:success].first).to eq 'Your quiz solution has been submitted successfully.'
        end
      end

      context 'without submission data' do
        let(:params) { super().merge(submission: nil) }

        it 'marks the submission as submitted' do
          create_submission
          expect(submission.reload.submitted?).to be true
        end

        it 'redirects to the submission and notifies about missing answers' do
          create_submission
          expect(response).to redirect_to course_item_quiz_submission_url(
            id: short_submission_id,
            highest_score: false
          )
          expect(flash[:error].first).to eq 'No answers were submitted for your quiz solution.'
        end
      end
    end

    context 'not submitting within the time limit' do
      let(:submission_created_at) { 1.day.ago }

      it 'marks the submission as submitted' do
        create_submission
        expect(submission.reload.submitted?).to be true
      end

      it 'redirects to the submission and notifies about the exceeded time limit' do
        create_submission
        expect(response).to redirect_to course_item_quiz_submission_url(
          id: short_submission_id,
          highest_score: false
        )
        expect(flash[:error].first).to eq 'The time for your active quiz is up.'
      end
    end
  end

  context 'for a quiz without time limit' do
    let(:unlimited_time) { true }

    it 'updates the submission with selected answers' do
      create_submission
      expect(submission.reload).to have_attributes(submitted?: true, points: 5)
    end

    it 'redirects to and confirms successful submission' do
      create_submission
      expect(response).to redirect_to course_item_quiz_submission_url(
        id: short_submission_id,
        highest_score: false
      )
      expect(flash[:success].first).to eq 'Your quiz solution has been submitted successfully.'
    end

    context 'and with unlimited attempts' do
      let(:unlimited_time) { true }
      let(:unlimited_attempts) { true }

      it 'updates the submission with selected answers' do
        create_submission
        expect(submission.reload).to have_attributes(submitted?: true, points: 5)
      end

      it 'redirects to the quiz item and confirms successful submission' do
        create_submission
        expect(response).to redirect_to course_item_url(id: short_item_id)
        expect(flash[:success].first).to eq 'Your quiz solution has been submitted successfully.'
      end
    end
  end
end
