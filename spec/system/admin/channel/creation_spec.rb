# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: Create Channel', type: :system do
  let(:user) { create(:'account_service/user', :admin) }

  before do
    sign_in(user:)
  end

  it 'creates a channel with a description entered in the Markdown editor' do
    visit '/channels/new'

    fill_in 'Code', with: 'subset'
    fill_in 'Name (English)', with: 'Important subset of courses'
    fill_in 'Name (German)', with: 'Wichtige Teilmenge von Kursen'
    fill_markdown_editor 'Description (in English)', with: 'English description'

    click_link_or_button 'Save'

    expect(page).to have_text 'The channel has been created.'
    channel = CourseService::Channel.find_by!(code: 'subset')
    expect(channel.description.fetch('en').strip).to eq('English description')
  end
end
