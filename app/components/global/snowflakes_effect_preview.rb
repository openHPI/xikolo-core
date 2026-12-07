# frozen_string_literal: true

module Global
  class SnowflakesEffectPreview < ViewComponent::Preview
    def default
      component = Global::SnowflakesEffect.new
      component.define_singleton_method(:render?) { true }
      render component
    end
  end
end
