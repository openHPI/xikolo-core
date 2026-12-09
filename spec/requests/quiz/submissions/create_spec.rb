# frozen_string_literal: true

require 'spec_helper'

describe 'Quiz: Submissions: Create', type: :request do
  subject(:create_submission) do
    post "/learn/#{course.course_code}/items/#{item.id}/quiz_submission", params:
  end

  let(:user) { create(:'account_service/user') }
  let(:course_context) { create(:'account_service/context') }
  let(:course) { create(:course, :active, context_id: course_context.id) }
  let(:section) { create(:section, course:, published: true) }
  let(:item) { create(:item, section:, content: quiz, exercise_type: 'main') }
  let(:quiz) do
    create(:'quiz_service/quiz', allowed_attempts:, unlimited_time:, unlimited_attempts:)
  end
  let(:question) { create(:'quiz_service/multiple_choice_question', quiz:, points: 5) }
  let(:answer) { create(:'quiz_service/answer', question:, correct: true) }
  let(:allowed_attempts) { 1 }
  let(:unlimited_time) { false }
  let(:unlimited_attempts) { false }
  let(:submission_created_at) { 30.minutes.ago }
  let(:submission) do
    create(:'quiz_service/quiz_submission', quiz:, user:, course_id: course.id, created_at: submission_created_at)
  end
  let(:params) do
    {quiz_id: quiz.id, quiz_submission_id: submission.id, submission: {question.id => answer.id}}
  end
  let(:item_url) { course_item_url(course_id: course.course_code, id: short_uuid(item.id)) }
  let(:results_url) do
    course_item_quiz_submission_url(course_id: course.course_code, item_id: item.id,
      id: short_uuid(submission.id), highest_score: false)
  end

  before do
    role = create(:'account_service/role', permissions: %w[course.content.access.available])
    create(:'account_service/grant', principal: user, role:, context: course_context)
    sign_in(user:)
    create(:enrollment, course:, user_id: user.id)
  end

  it 'refuses to hand in an attempt belonging to another learner' do
    submission.update!(user: create(:'account_service/user'))

    create_submission

    expect(submission.reload.submitted?).to be false
    expect(response).to redirect_to item_url
    expect(flash[:error]).to include 'Your quiz solution has not been submitted correctly.'
  end

  it 'keeps the original answers when the learner submits again' do
    wrong_answer = create(:'quiz_service/answer', question:, correct: false)
    submission.update_submission!(answers: {question.id => wrong_answer.id}, finalize: true)

    create_submission

    expect(submission.reload.points).to eq(0)
    expect(submission.quiz_submission_questions.sole.quiz_submission_answers.sole.quiz_answer_id).to eq(wrong_answer.id)
  end

  it 'stores the selected answer and shows the result after the only attempt' do
    create_submission

    expect(submission.reload).to have_attributes(submitted?: true, points: 5)
    expect(submission.quiz_submission_questions.sole.quiz_submission_answers.sole.quiz_answer_id).to eq(answer.id)
    expect(response).to redirect_to results_url
    expect(flash[:success]).to include 'Your quiz solution has been submitted successfully.'
  end

  context 'when handing in a finalized attempt again' do
    let(:submission) { super().tap {|attempt| attempt.update_submission!(finalize: true) } }

    before { create(:'quiz_service/additional_quiz_attempt', quiz_id: quiz.id, user_id: user.id, count: 1) }

    it 'keeps a granted attempt available' do
      create_submission

      expect(response).to redirect_to item_url
    end
  end

  context 'without a quiz ID' do
    let(:params) { super().except(:quiz_id) }

    it 'redirects to the item without submitting the attempt' do
      create_submission

      expect(submission.reload.submitted?).to be false
      expect(response).to redirect_to item_url
      expect(flash[:error]).to include 'Your quiz solution has not been submitted correctly.'
    end
  end

  context 'when an answer refers to a question that no longer exists' do
    let(:params) { super().merge(submission: {SecureRandom.uuid => answer.id}) }

    it 'finalizes the attempt without storing the rejected answer' do
      create_submission

      expect(submission.reload).to have_attributes(submitted?: true, points: 0)
      expect(submission.quiz_submission_questions).to be_empty
      expect(response).to redirect_to results_url
    end
  end

  context 'when another attempt remains' do
    let(:allowed_attempts) { 2 }

    it 'redirects back to the item after submitting' do
      create_submission

      expect(submission.reload.submitted?).to be true
      expect(response).to redirect_to item_url
    end
  end

  context 'when the learner is using the last of several attempts' do
    let(:allowed_attempts) { 2 }

    before { create(:'quiz_service/quiz_submission', :submitted, quiz:, user:, course_id: course.id) }

    it 'shows the result after submitting' do
      create_submission

      expect(submission.reload.submitted?).to be true
      expect(response).to redirect_to results_url
    end
  end

  context 'without submitted answers' do
    let(:params) { super().except(:submission) }

    it 'finalizes the attempt and shows the missing answers message' do
      create_submission

      expect(submission.reload.submitted?).to be true
      expect(response).to redirect_to results_url
      expect(flash[:error]).to include 'No answers were submitted for your quiz solution.'
    end
  end

  context 'after the time limit' do
    let(:submission_created_at) { 1.day.ago }

    it 'finalizes the attempt without recording the answers' do
      create_submission

      expect(submission.reload.submitted?).to be true
      expect(submission.quiz_submission_questions).to be_empty
      expect(response).to redirect_to results_url
      expect(flash[:error]).to include 'The time for your active quiz is up.'
    end

    context 'when the quiz has unlimited time' do
      let(:unlimited_time) { true }

      it 'still saves the answer and shows the result' do
        create_submission

        expect(submission.quiz_submission_questions.sole.quiz_submission_answers.sole.quiz_answer_id).to eq(answer.id)
        expect(response).to redirect_to results_url
      end
    end
  end

  context 'when the quiz allows unlimited attempts' do
    let(:unlimited_attempts) { true }

    it 'redirects back to the item after submitting' do
      create_submission

      expect(submission.reload.submitted?).to be true
      expect(response).to redirect_to item_url
    end
  end
end
