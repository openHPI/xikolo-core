# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: Channels', type: :request do
  let(:code) { 'study-at-hpi' }
  let(:title_translations) { {'en' => 'Study at HPI', 'de' => 'Studieren am HPI'} }
  let(:description) { {'en' => 'English description', 'de' => 'German description'} }
  let(:params) do
    {
      channel: {
        code:,
        title_en: title_translations.fetch('en'),
        title_de: title_translations.fetch('de'),
        description_en: description.fetch('en'),
        description_de: description.fetch('de'),
        public: '1',
      },
    }
  end

  before { sign_in(user: create(:'account_service/user', :admin)) }

  it 'links to the FAQ index for each channel' do
    channel = create(:'course_service/channel', code:)

    get admin_channels_path

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.at_css("a[href='#{admin_channel_faqs_path(channel)}']")).to be_present
  end

  it 'creates a channel with the submitted titles and descriptions' do
    post(channels_path, params:)

    expect(response).to redirect_to(admin_channels_path)
    expect(CourseService::Channel.sole).to have_attributes(code:, title_translations:, description:)
  end

  it 'updates a channel with the submitted titles and descriptions' do
    channel = create(:'course_service/channel', code:)

    patch(channel_path(channel.code), params:)

    expect(response).to redirect_to(admin_channels_path)
    expect(channel.reload).to have_attributes(title_translations:, description:)
  end
end
