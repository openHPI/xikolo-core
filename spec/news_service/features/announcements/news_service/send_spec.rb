# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'Announcements: Send email to all recipients', type: :feature do
  let(:announcement) { create(:'news_service/announcement', :with_url_in_content, recipients:) }

  let(:bob) { create(:'account_service/user', primary_email_address: 'bob@example.org') }
  let(:alice) { create(:'account_service/user', primary_email_address: 'alice@example.org') }
  let(:group) { create(:'account_service/group') }
  let(:recipients) do
    ["urn:x-xikolo:account:group:#{group.name}", "urn:x-xikolo:account:user:#{bob.id}"]
  end

  before do
    [bob, alice].each {|user| create(:'account_service/membership', group:, user:) }
  end

  it 'sends an email to all disjunct users' do
    perform_enqueued_jobs do
      NewsService::Message::Create.call(announcement)
    end

    messages = ActionMailer::Base.deliveries
    expect(messages.flat_map(&:to)).to contain_exactly('bob@example.org', 'alice@example.org')

    expect(messages.first.html_part.body.decoded).to include('click on <a')
  end
end
