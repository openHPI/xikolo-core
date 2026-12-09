# frozen_string_literal: true

require 'spec_helper'

describe QuizService::QuizSubmission, type: :model do
  subject(:quiz_submission) { described_class.create params }

  let(:params) { {} }

  describe '#snapshot!' do
    it 'preserves saved answers when hand-in wins the race for the lock' do
      submission = create(:'quiz_service/quiz_submission')
      question_id = SecureRandom.uuid
      saved_answers = {question_id => SecureRandom.uuid}
      delayed_answers = {question_id => SecureRandom.uuid}
      snapshot = submission.snapshot!(saved_answers)
      autosaving_submission = described_class.find(submission.id)

      allow(autosaving_submission).to receive(:with_lock).and_wrap_original do |lock, &save_snapshot|
        submission.update_submission!(finalize: true)
        lock.call(&save_snapshot)
      end

      expect { autosaving_submission.snapshot!(delayed_answers) }
        .to raise_error(StandardError, 'Cannot save a snapshot after hand-in')
      expect(snapshot.reload.data).to eq(saved_answers)
    end
  end

  describe '#questions' do
    it 'returns only the assigned questions in the saved order for a pooled quiz' do
      quiz = create(:'quiz_service/quiz', question_pool: true)
      attempt = create(:'quiz_service/quiz_submission', quiz:)
      first = create(:'quiz_service/multiple_choice_question', quiz:, position: 2)
      second = create(:'quiz_service/multiple_choice_question', quiz:, position: 1)
      create(:'quiz_service/multiple_choice_question', quiz:, position: 3)
      attempt.quiz_submission_questions.create!(quiz_question_id: second.id, position: 2)
      attempt.quiz_submission_questions.create!(quiz_question_id: first.id, position: 1)

      expect(attempt.questions).to eq([first, second])
    end
  end

  describe '#update_submission! when finalizing' do
    let(:submission) { create(:'quiz_service/quiz_submission', created_at: 2.hours.ago) }

    it 'finalizes a late hand-in and queues its result and question statistics' do
      question = create(:'quiz_service/multiple_choice_question', quiz: submission.quiz)

      freeze_time do
        expect { submission.update_submission!(finalize: true) }
          .to have_enqueued_job(QuizService::ReportQuizResultsJob).with(submission.id).once
          .and have_enqueued_job(QuizService::UpdateQuestionStatisticsJob)
          .with(question.id, Time.current.to_s).at(2.hours.from_now).once

        expect(submission.reload).to have_attributes(
          submitted?: true,
          quiz_submission_time: Time.current,
          quiz_version_at: submission.quiz_access_time
        )
      end
    end

    it 'queues only one report when a hand-in also includes an adjustment' do
      expect { submission.update_submission!(finalize: true, fudge_points: 2.0) }
        .to have_enqueued_job(QuizService::ReportQuizResultsJob).with(submission.id).once

      expect(submission.reload).to have_attributes(submitted?: true, fudge_points: 2.0)
    end

    it 'preserves the original hand-in time and skips reporting on a repeated hand-in' do
      submission.update_submission!(finalize: true)

      original_time = submission.reload.quiz_submission_time

      travel(1.minute) do
        expect { submission.update_submission!(finalize: true) }.not_to have_enqueued_job(QuizService::ReportQuizResultsJob)
        expect(submission.reload.quiz_submission_time).to eq original_time
      end
    end
  end

  describe '#update_submission! when recording answers' do
    let(:submission) { create(:'quiz_service/quiz_submission') }
    let(:choice) { create(:'quiz_service/multiple_choice_question', quiz: submission.quiz, points: 3.0) }
    let(:correct_choice) { create(:'quiz_service/text_answer', question: choice) }

    it 'stores scalar and array answers with their respective scores' do
      selection = create(:'quiz_service/multiple_answer_question', quiz: submission.quiz, points: 5.0)
      selected = create(:'quiz_service/text_answer', question: selection)

      submission.update_submission!(answers: {choice.id => correct_choice.id, selection.id => [selected.id]})

      questions = submission.quiz_submission_questions.index_by(&:quiz_question_id)
      expect(questions.fetch(choice.id).quiz_submission_answers.sole.quiz_answer_id).to eq correct_choice.id
      expect(questions.fetch(selection.id).quiz_submission_answers.sole.quiz_answer_id).to eq selected.id
      expect(submission.quiz_submission_questions.pluck(:quiz_question_id, :points))
        .to contain_exactly([choice.id, 3.0], [selection.id, 5.0])
    end

    it 'reuses an existing question and gives no points for an incorrect selection' do
      existing = create(:'quiz_service/quiz_submission_question',
        quiz_submission: submission, quiz_question_id: choice.id)
      incorrect = create(:'quiz_service/text_answer', question: choice, correct: false)

      submission.update_submission!(answers: {choice.id => incorrect.id})

      expect(submission.quiz_submission_questions.sole).to eq existing
      expect(existing.reload.points).to eq 0.0
    end

    it 'stores an answer ID from another question and gives no points for it' do
      other_question = create(:'quiz_service/multiple_choice_question', quiz: submission.quiz)
      other_answer = create(:'quiz_service/text_answer', question: other_question, correct: true)

      submission.update_submission!(answers: {choice.id => other_answer.id})

      recorded_question = submission.quiz_submission_questions.sole
      expect(recorded_question.quiz_submission_answers.sole.quiz_answer_id).to eq other_answer.id
      expect(recorded_question.points).to eq 0.0
    end

    it 'rejects a delayed hand-in after recovery records answers on a finalized attempt' do
      snapshot = submission.snapshot!({choice.id => correct_choice.id})
      submission.update_submission!(finalize: true)
      hand_in = described_class.find(submission.id)
      other_choice = create(:'quiz_service/text_answer', question: choice, correct: false)

      snapshot.recover!

      expect do
        hand_in.update_submission!(answers: {choice.id => other_choice.id}, finalize: true)
      end.to raise_error(ActiveRecord::RecordInvalid)
      expect(submission.quiz_submission_answers.sole.quiz_answer_id).to eq(correct_choice.id)
    end

    context 'with a question pool' do
      let(:submission) do
        quiz = create(:'quiz_service/quiz', question_pool: true)
        create(:'quiz_service/quiz_submission', quiz:)
      end

      it 'rolls back assigned answers when the batch also contains an unassigned question' do
        assignment = create(:'quiz_service/quiz_submission_question',
          quiz_submission: submission, quiz_question_id: choice.id, points: 0)
        unassigned = create(:'quiz_service/multiple_choice_question', quiz: submission.quiz)
        unassigned_answer = create(:'quiz_service/text_answer', question: unassigned)

        expect do
          submission.update_submission!(answers: {choice.id => correct_choice.id, unassigned.id => unassigned_answer.id})
        end.to raise_error(ActiveRecord::RecordInvalid)

        expect(submission.quiz_submission_questions.reload.sole).to eq assignment
        expect(assignment.reload.points).to eq 0
        expect(assignment.quiz_submission_answers).to be_empty
      end
    end
  end

  its(:quiz_access_time) { is_expected.to eq quiz_submission.created_at }

  context 'with quiz_submission_time set' do
    let(:params) { {quiz_submission_time: DateTime.now.in_time_zone} }

    its(:submitted?) { is_expected.to be_truthy }
  end

  context 'without quiz_submission_time set' do
    let(:params) { {quiz_submission_time: nil} }

    its(:submitted?) { is_expected.to be_falsey }
  end

  context 'with two questions' do
    let(:params) { {id: '00000000-0000-4444-8888-000000000001'} }

    before do
      create(:'quiz_service/quiz_submission_question', quiz_submission:)
      create(:'quiz_service/quiz_submission_question', quiz_submission:)
    end

    its(:question_count) { is_expected.to eq(2) }
    its(:points) { is_expected.to eq(4.0) }
  end

  context 'with floating points' do
    let(:params) { {id: '00000000-0000-4444-8888-000000000001'} }

    before do
      create(:'quiz_service/quiz_submission_question', quiz_submission:, points: Rational(4, 3))
      create(:'quiz_service/quiz_submission_question', quiz_submission:, points: Rational(4, 3))
    end

    it 'rounds points to one decimal' do
      expect(quiz_submission.points).to eq 2.7
    end
  end

  context 'without question' do
    its(:question_count) { is_expected.to eq(0) }
    its(:points) { is_expected.to eq(0) }
  end

  describe '#passed?' do
    it 'uses the default exam threshold when none was stored' do
      quiz = create(:'quiz_service/quiz', question_pool: true, pass_percentage: nil)
      question = create(:'quiz_service/multiple_choice_question', quiz:, points: 10)
      submission = create(:'quiz_service/quiz_submission', :submitted, quiz:)
      result = create(:'quiz_service/quiz_submission_question', quiz_submission: submission, question:, points: 6.9)

      expect(submission).not_to be_passed

      result.update!(points: 7)
      expect(submission.reload).to be_passed
    end
  end

  describe '#score_percentage' do
    it 'returns the unrounded percentage of points available in the assigned questions' do
      quiz = create(:'quiz_service/quiz', question_pool: true)
      assigned_question = create(:'quiz_service/multiple_choice_question', quiz:, points: 3)
      create(:'quiz_service/multiple_choice_question', quiz:, points: 1)
      submission = create(:'quiz_service/quiz_submission', :submitted, quiz:)
      create(:'quiz_service/quiz_submission_question',
        quiz_submission: submission, quiz_question_id: assigned_question.id, points: 2)

      percentage = submission.score_percentage

      expect(percentage).to be_within(0.000001).of(66.6666667)
    end

    it 'returns zero when no points are available' do
      submission = create(:'quiz_service/quiz_submission', :submitted)

      percentage = submission.score_percentage

      expect(percentage).to eq 0
    end
  end

  describe '(scopes)' do
    describe '#by_user' do
      subject(:scope) { described_class.by_user(user_id) }

      let(:user_id) { create(:'account_service/user').id }

      before do
        quiz = create(:'quiz_service/quiz')
        create(:'quiz_service/quiz_submission', :submitted, quiz:, user_id:)
        create(:'quiz_service/quiz_submission', quiz:, user_id:)
        create(:'quiz_service/quiz_submission', user_id:)
        create(:'quiz_service/quiz_submission', quiz:)
      end

      it 'returns all submissions by that user' do
        expect(scope.map(&:user_id)).to eq [user_id, user_id, user_id]
      end
    end

    describe '#unsubmitted' do
      subject(:scope) { described_class.unsubmitted }

      before do
        quiz = create(:'quiz_service/quiz')
        create_list(:'quiz_service/quiz_submission', 2, quiz:)
        create_list(:'quiz_service/quiz_submission', 3, :submitted, quiz:)
      end

      it 'returns all unsubmitted submissions' do
        expect(scope.count).to eq 2
        expect(scope.any?(&:submitted?)).to be false
      end
    end
  end
end
