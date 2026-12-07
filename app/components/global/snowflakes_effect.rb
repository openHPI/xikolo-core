# frozen_string_literal: true

module Global
  class SnowflakesEffect < ApplicationComponent
    def initialize(show_on: [])
      @show_on = show_on
    end

    def render?
      @show_on.include?("#{controller.controller_path}##{controller.action_name}")
    end
  end
end
