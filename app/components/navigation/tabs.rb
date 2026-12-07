# frozen_string_literal: true

class Navigation::Tabs < ApplicationComponent
  renders_many :tabs, ->(href: nil, controls: nil, active: false, &block) do
    if href
      link_to href, class: 'x-tab flex-nowrap gap-2 whitespace-nowrap', aria: {current: ('page' if active)}, &block
    else
      @active_panel = controls if active
      tag.button type: 'button', role: 'tab', class: 'x-tab flex-1 flex-nowrap gap-2 whitespace-nowrap',
        id: tab_id(controls), tabindex: (active ? 0 : -1), aria: {controls: panel_id(controls), selected: active},
        data: {tabs_target: 'tab', action: 'tabs#select keydown->tabs#navigate'}, &block
    end
  end

  renders_many :panels, ->(id:, &block) do
    tag.div role: 'tabpanel', class: 'pt-6', id: panel_id(id), hidden: id != @active_panel,
      aria: {labelledby: tab_id(id)}, data: {tabs_target: 'panel'}, &block
  end

  def initialize(label:)
    @label = label
    @id = "navigation-tabs-#{SecureRandom.uuid}"
  end

  private

  def panel_id(id)
    "#{@id}-#{id}"
  end

  def tab_id(id)
    "#{panel_id(id)}-tab"
  end
end
