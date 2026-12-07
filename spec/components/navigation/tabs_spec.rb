# frozen_string_literal: true

require 'spec_helper'

describe Navigation::Tabs, type: :component do
  it 'renders page links and marks the current destination' do
    render_inline(described_class.new(label: 'Dashboard navigation')) do |component|
      component.with_tab(href: '/dashboard', active: true) { 'Dashboard' }
      component.with_tab(href: '/profile') { 'Profile' }
    end

    expect(page).to have_selector(:element, 'nav', 'aria-label': 'Dashboard navigation')
    expect(page).to have_link('Dashboard', href: '/dashboard')
    expect(page).to have_link('Profile', href: '/profile')
    expect(page.find_link('Dashboard')['aria-current']).to eq('page')
    expect(page.find_link('Profile')['aria-current']).to be_nil
  end

  it 'shows only the panel of the selected tab' do
    render_inline(described_class.new(label: 'Quiz editor')) do |component|
      component.with_tab(controls: 'properties') { 'Quiz settings' }
      component.with_tab(controls: 'questions', active: true) { 'Questions' }
      component.with_panel(id: 'properties') { 'Edit settings' }
      component.with_panel(id: 'questions') { 'Edit questions' }
    end

    expect(page).to have_button('Quiz settings')
    expect(page.find_button('Quiz settings')['aria-selected']).to eq('false')
    expect(page.find_button('Questions')['aria-selected']).to eq('true')
    expect(page).to have_selector(:element, text: 'Edit questions', exact_text: true)
    expect(page).to have_no_selector(:element, text: 'Edit settings', exact_text: true)
    expect(page).to have_selector(:element, text: 'Edit settings', exact_text: true, visible: :hidden)
  end
end
