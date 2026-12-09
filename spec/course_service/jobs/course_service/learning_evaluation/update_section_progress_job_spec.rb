# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CourseService::LearningEvaluation::UpdateSectionProgressJob, type: :job do
  subject(:perform) do
    perform_enqueued_jobs do
      described_class.perform_later(section, user)
    end
  end

  let(:section) { create(:'course_service/section') }
  let(:user) { create(:'account_service/user') }

  describe '#perform' do
    it 'generates a section progress' do
      expect { perform }.to change(CourseService::SectionProgress, :count).from(0).to(1)
    end

    it 'handles jobs already queued with IDs' do
      expect do
        perform_enqueued_jobs { described_class.perform_later(section.id, user.id) }
      end.to change(CourseService::SectionProgress, :count).from(0).to(1)
    end
  end
end
