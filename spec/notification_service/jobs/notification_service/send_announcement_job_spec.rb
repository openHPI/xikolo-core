# frozen_string_literal: true

require 'spec_helper'

describe NotificationService::SendAnnouncementJob, type: :job do
  subject(:perform_job) { described_class.perform_now(payload) }

  let(:news) { create(:'news_service/news', :global, :published, :with_german_translation) }
  let(:receiver) { create(:'account_service/user') }

  let(:payload) do
    {
      key: 'news.announcement',
      receiver_id: receiver.id,
      payload: {
        news_id: news.id,
        course_id: generate(:course_id),
        test: false,
        subject: {en: 'A new announcement'},
      },
    }
  end

  it 'sends an announcement email' do
    expect { perform_job }
      .to change(ActionMailer::Base.deliveries, :count).by(1)
  end

  it 'creates a MailLog entry' do
    expect { perform_job }
      .to change(NotificationService::MailLog, :count).by(1)
  end
end
