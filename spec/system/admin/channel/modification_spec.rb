# frozen_string_literal: true

require 'spec_helper'

describe 'Admin: Modify Channel', type: :system do
  before do
    sign_in(user: create(:'account_service/user', :admin))
  end

  it 'prefills the form and saves an edited Markdown description' do
    channel = create(
      :'course_service/channel',
      code: 'subset',
      description: {'de' => 'Deutsch!', 'en' => 'English!'},
      title_translations: {'de' => 'Mein Channel', 'en' => 'My channel'}
    )

    visit '/channels/subset/edit'

    expect(page).to have_field('Code', with: 'subset')
    expect(page).to have_field('Name (English)', with: 'My channel')
    expect(page).to have_field('Name (German)', with: 'Mein Channel')
    expect(page).to have_markdown_editor('Description (in English)', with: 'English!')
    expect(page).to have_markdown_editor('Description (in German)', with: 'Deutsch!')
    fill_markdown_editor 'Description (in German)', with: 'Deutsch'

    click_link_or_button 'Save'

    expect(page).to have_text 'The channel has been updated.'
    expect(channel.reload.description.fetch('de').strip).to eq('Deutsch')
  end
end
