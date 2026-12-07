# frozen_string_literal: true

require 'spec_helper'

describe NotificationService::SendNotificationJob, type: :job do
  subject(:perform_job) { described_class.perform_now(payload) }

  let(:receiver_id) { create(:'account_service/user').id }

  describe 'a new post in a forum thread' do
    let(:payload) do
      {
        key: 'pinboard.new_post',
        receiver_id: receiver_id,
        payload: {
          timestamp: DateTime.now.iso8601,
          text: 'Long text with URLs http://google.com/search',
          html: '<p>Long text with URLs <a href="http://google.com/search">http://google.com/search</a></p>',
          username: 'TheoRetisch',
          user_name: 'TheoRetisch',
          course_name: 'A Course',
          link: '/questions/123',
        },
      }
    end

    it 'sends an email' do
      expect { perform_job }
        .to change(ActionMailer::Base.deliveries, :count).by(1)
    end

    context 'with deleted user' do
      let(:receiver_id) { SecureRandom.uuid }

      it 'does not send an email' do
        expect { perform_job }
          .not_to change(ActionMailer::Base.deliveries, :count)
      end
    end
  end
end
