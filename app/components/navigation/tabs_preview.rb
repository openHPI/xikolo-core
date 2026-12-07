# frozen_string_literal: true

module Navigation
  class TabsPreview < ViewComponent::Preview
    # Use the `with_tab` slot to provide tab elements.
    def default
      render Navigation::Tabs.new(label: 'Course navigation') do |component|
        component.with_tab(href: '#details') { 'Details' }
        component.with_tab(href: '#progress') { 'Progress' }
        component.with_tab(href: '#forum') { 'Forum' }
      end
    end

    # Use the `active` parameter to indicate the currently active item.
    # @label Active state
    def active
      render Navigation::Tabs.new(label: 'Course navigation') do |component|
        component.with_tab(href: '#details') { 'Details' }
        component.with_tab(href: '#progress', active: true) { 'Progress' }
        component.with_tab(href: '#forum') { 'Forum' }
      end
    end

    # The string provided as `controls` of `with_tab` must match the `id` param of `with_panel`.
    def tabpanels
      render_with_template
    end
  end
end
