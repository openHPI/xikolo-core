# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Announcement: Messages: Create', type: :request do
  subject(:resource) { announcement_resource.rel(:messages).post(payload).value! }

  let(:service) { restify_with_headers(news_service_url).get.value! }
  let(:announcement_resource) { service.rel(:announcement).get({id: announcement.id}).value! }
  let(:announcement) { create(:'news_service/announcement') }
  let(:payload) { {} }
  let(:bob) { create(:'account_service/user', primary_email_address: 'bob@example.org') }
  let(:alice) { create(:'account_service/user', primary_email_address: 'alice@example.org') }
  let(:treatment) { create(:'account_service/treatment') }

  context 'without attributes' do
    it 'responds with 400 Bad Request' do
      expect { resource }.to raise_error(Restify::BadRequest)
    end
  end

  describe 'trigger test email' do
    let(:payload) do
      {creator_id: generate(:user_id), test: true, recipients: [user], consents: []}
    end
    let(:user) { build(:'recipient:user', id: bob.id) }

    it 'persists a message record' do
      perform_enqueued_jobs { resource }

      expect(announcement.messages.count).to eq 1
      expect(announcement.messages.first.status).to eq 'sending'
    end

    it 'sends an email to the specified recipient' do
      perform_enqueued_jobs { resource }

      assert_performed_jobs 3

      mails = ActionMailer::Base.deliveries
      expect(mails.count).to eq 1
      expect(mails.last.to).to eq %w[bob@example.org]
      expect(mails.last.body.encoded).to include 'This is a test message, only you received this!'
    end

    context 'with consent filter' do
      let(:payload) { super().merge(consents: [treatment.group.name]) }

      context 'and the user has consented' do
        before { create(:'account_service/consent', treatment:, user: bob) }

        it 'persists a message record' do
          perform_enqueued_jobs { resource }

          expect(announcement.messages.count).to eq 1
          expect(announcement.messages.first.status).to eq 'sending'
        end

        it 'sends an email to the specified recipient' do
          perform_enqueued_jobs { resource }

          mails = ActionMailer::Base.deliveries
          expect(mails.count).to eq 1
          expect(mails.last.to).to eq %w[bob@example.org]
          expect(mails.last.body.encoded).to include 'This is a test message, only you received this!'
        end
      end

      context 'and the user has not consented' do
        it 'persists a message record' do
          perform_enqueued_jobs { resource }

          expect(announcement.messages.count).to eq 1
          expect(announcement.messages.first.status).to eq 'sending'
        end

        it 'does not send an email to the specified recipient' do
          perform_enqueued_jobs { resource }

          mails = ActionMailer::Base.deliveries
          expect(mails.count).to be_zero
        end
      end
    end
  end

  describe 'trigger a real message' do
    let(:payload) { {creator_id: generate(:user_id), recipients: [group], consents: []} }
    let(:recipient_group) { create(:'account_service/group') }
    let(:group) { build(:'recipient:group', id: recipient_group.name) }

    before do
      [bob, alice].each {|user| create(:'account_service/membership', group: recipient_group, user:) }
    end

    it 'persists a message record' do
      perform_enqueued_jobs { resource }

      expect(announcement.messages.count).to eq 1
      expect(announcement.messages.first.status).to eq 'sending'
    end

    it 'sends an email to all recipients' do
      perform_enqueued_jobs { resource }

      mails = ActionMailer::Base.deliveries
      expect(mails.count).to eq 2
      expect(mails.flat_map(&:to)).to contain_exactly('alice@example.org', 'bob@example.org')
      expect(mails.last.body.encoded).not_to include 'This is a test message, only you received this!'
    end

    context 'with consent filter' do
      let(:payload) { super().merge(consents: [treatment.group.name]) }

      context 'and some users have consented' do
        before { create(:'account_service/consent', treatment:, user: bob) }

        it 'persists a message record' do
          perform_enqueued_jobs { resource }

          expect(announcement.messages.count).to eq 1
          expect(announcement.messages.first.status).to eq 'sending'
        end

        it 'sends an email to recipients who consented' do
          perform_enqueued_jobs { resource }

          mails = ActionMailer::Base.deliveries
          expect(mails.count).to eq 1
          expect(mails.last.to).to eq %w[bob@example.org]
          expect(mails.last.body.encoded).not_to include 'This is a test message, only you received this!'
        end
      end

      context 'and the recipients have not consented' do
        it 'persists a message record' do
          perform_enqueued_jobs { resource }

          expect(announcement.messages.count).to eq 1
          expect(announcement.messages.first.status).to eq 'sending'
        end

        it 'does not send an email' do
          perform_enqueued_jobs { resource }

          mails = ActionMailer::Base.deliveries
          expect(mails.count).to be_zero
        end
      end
    end
  end
end
