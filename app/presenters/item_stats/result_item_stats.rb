# frozen_string_literal: true

# generic item stats for all items with results
module ItemStats
  class ResultItemStats < BaseStats
    def facts
      return @facts if defined? @facts

      percentage_avg = format(
        '%.2f',
        stats.avg_points / stats.max_points * 100
      )

      facts = [
        I18n.t(
          'course.admin.item_stats.result.submissions',
          submissions: stats.total_submissions,
          users: stats.total_submissions_distinct
        ),
        I18n.t(
          'course.admin.item_stats.result.perfect_submissions',
          submissions: stats.perfect_submissions,
          users: stats.perfect_submissions_distinct
        ),
        I18n.t(
          'course.admin.item_stats.result.points',
          avg: format('%.2f', stats.avg_points),
          percentage_avg:,
          max_points: stats.max_points
        ),
      ]

      @facts = facts.map(&:html_safe)
    end

    def facts_icon
      'money-check-pen'
    end

    def submissions?
      stats.total_submissions.positive?
    end

    def submission_limit_exceeded?
      stats.total_submissions > submission_limit
    end

    def submission_limit
      Xikolo.config.quiz_item_statistics_submission_limit
    end

    private

    def stats
      @item.stats
    end
  end
end
