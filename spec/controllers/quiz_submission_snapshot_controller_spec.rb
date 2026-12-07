# frozen_string_literal: true

require 'spec_helper'

describe QuizSubmissionSnapshotController, type: :controller do
  describe '#create' do
    subject(:action) { post :create, params: }

    let(:params) { {course_id: generate(:course_id), item_id: generate(:item_id)} }
    let(:json) { response.parsed_body }

    context 'as a guest' do
      it { is_expected.to have_http_status :forbidden }
    end

    context 'when logged in' do
      let(:user) { create(:'account_service/user') }
      let(:item) { create(:'course_service/item', :quiz) }
      let(:submission_record) do
        create(:'quiz_service/quiz_submission', user:, quiz: item.content, course_id: item.course_id)
      end
      let(:params) do
        {course_id: item.course_id, item_id: UUID4(item.id).to_param, quiz_submission_id: submission_record.id, submission:}
      end
      let(:submission) do
        {
          SecureRandom.uuid => [SecureRandom.uuid, SecureRandom.uuid],
          SecureRandom.uuid => SecureRandom.uuid,
        }
      end

      before { sign_in(user:) }

      context 'when saving succeeds' do
        it 'returns new timestamp in response' do
          action

          expect(response).to have_http_status :ok
          expect(json['success']).to be true
          expect(json['timestamp']).to eq submission_record.reload.quiz_submission_snapshot.updated_at.as_json
          expect(submission_record.quiz_submission_snapshot.data).to eq submission
        end

        it 'stores the raw submission hash' do
          action

          expect(submission_record.reload.quiz_submission_snapshot.data).to eq submission
        end
      end

      context 'when saving the snapshot fails' do
        let(:params) { super().merge(quiz_submission_id: SecureRandom.uuid) }

        it 'responds with error information' do
          action
          expect(response).to have_http_status :service_unavailable
          expect(json['success']).to be false
        end
      end

      context 'when the attempt has been handed in' do
        it 'preserves the autosave when a delayed save arrives' do
          saved_answers = {SecureRandom.uuid => SecureRandom.uuid}
          snapshot = submission_record.snapshot!(saved_answers)
          submission_record.update_submission!(finalize: true)

          expect { action }.to raise_error(StandardError, 'Cannot save a snapshot after hand-in')
          expect(snapshot.reload.data).to eq(saved_answers)
        end
      end

      context 'when the attempt belongs to a different learner' do
        let(:submission_record) do
          create(:'quiz_service/quiz_submission', quiz: item.content, course_id: item.course_id)
        end

        it 'leaves the snapshot unchanged' do
          snapshot = submission_record.snapshot!({SecureRandom.uuid => SecureRandom.uuid})

          expect { action }.not_to change { snapshot.reload.data }
          expect(response).to have_http_status :service_unavailable
        end
      end

      context 'when the attempt and the route identify different quizzes' do
        let(:submission_record) { create(:'quiz_service/quiz_submission', user:, course_id: item.course_id) }

        it 'does not save a snapshot' do
          action

          expect(response).to have_http_status :service_unavailable
          expect(submission_record.reload.quiz_submission_snapshot).to be_nil
        end
      end

      context 'when the attempt and the route identify different courses' do
        let(:submission_record) do
          create(:'quiz_service/quiz_submission', user:, quiz: item.content, course_id: create(:'course_service/course').id)
        end

        it 'does not save a snapshot' do
          action

          expect(response).to have_http_status :service_unavailable
          expect(submission_record.reload.quiz_submission_snapshot).to be_nil
        end
      end
    end
  end
end
