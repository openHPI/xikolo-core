# frozen_string_literal: true

require 'spec_helper'

describe Global::FilterBar::LayoutToggle, type: :component do
  subject(:component) { described_class.new(selected: :list, paths:) }

  let(:paths) { {list: '/results?layout=list', grid: '/results'} }

  it 'offers both layouts as a labelled group and marks the selected one as current' do
    render_inline(component)

    expect(page).to have_css('[role="group"][aria-label="Layout"]')
    expect(page).to have_link('List view', href: '/results?layout=list') {|link| link['aria-current'] == 'true' }
    expect(page).to have_link('Grid view', href: '/results') {|link| link['aria-current'] == 'false' }
  end

  it 'replaces the history entry when switching layouts' do
    render_inline(component)

    expect(page).to have_css('a[data-turbo-action="replace"]', count: 2)
  end

  it 'accepts extra classes, e.g. to hide it where there is nothing to switch' do
    render_inline(described_class.new(selected: :grid, paths:, css_classes: 'max-sm:hidden'))

    expect(page).to have_css('[role="group"].max-sm\\:hidden')
  end
end
