# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: Modify Announcement', type: :system do
  let(:user) { create(:'account_service/user', :admin) }
  let!(:announcement) { create(:'news_service/announcement', author_id: user.id) }

  before { sign_in(user:) }

  it 'prefills the form and updates the announcement' do
    visit "/admin/announcements/#{announcement.id}/edit"

    within_fieldset('English') do
      expect(page).to have_field('Subject', with: 'English Subject')
      expect(page).to have_markdown_editor('Content', with: 'Oh, you gonna like my news...')
      fill_in 'Subject', with: 'This might interest you'
      fill_markdown_editor 'Content', with: 'Check it out!'
    end

    click_link_or_button 'Update announcement'

    expect(page).to have_text 'This might interest you'
    expect(announcement.reload.translations.fetch('en')).to include(
      'subject' => 'This might interest you',
      'content' => 'Check it out!'
    )
  end
end
