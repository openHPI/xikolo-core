# frozen_string_literal: true

require 'markdown_service'

# Preview all emails at http://localhost:3000/rails/mailers/notification
class NotificationPreview < ActionMailer::Preview
  def pinboard_new_post
    NotificationService::NotificationMailer.notification(
      receiver,
      'pinboard.new_post',
      {
        user_id: receiver.id,
        username: receiver.name,
        user_name: receiver.name,
        topic_id: SecureRandom.uuid,
        topic_title: 'What do you think?',
        thread_title: 'What do you think?',
        topic_author_id: receiver.id,
        comment_id: SecureRandom.uuid,
        text: 'What a great post.',
        html: MarkdownService.render_html('What a great post.'),
        course_code: 'elearning101',
        course_name: 'All about online teaching',
        answer_author_name: 'Rüdiger',
        timestamp: 1.minute.ago.to_s,
        link: Xikolo.base_url.join('pinboard/post').to_s,
        **preview_unsubscribe_links(local_key: 'pinboard'),
      }
    )
  end

  def pinboard_new_thread
    NotificationService::NotificationMailer.notification(
      receiver,
      'pinboard.new_thread',
      {
        user_name: receiver.name,
        thread_title: 'What do you think?',
        text: 'What a great day for a new thread.',
        html: MarkdownService.render_html('What a great day for a new thread.'),
        course_name: 'All about online teaching',
        timestamp: 1.minute.ago.to_s,
        link: Xikolo.base_url.join('pinboard/post').to_s,
        **preview_unsubscribe_links(local_key: 'pinboard'),
      }
    )
  end

  def pinboard_blocked_item
    NotificationService::NotificationMailer.notification(
      receiver,
      'pinboard.blocked_item',
      {
        item_url: 'https://www.example.com',
        **preview_unsubscribe_links,
      }
    )
  end

  def course_announcement
    NotificationService::NotificationMailer.notification(
      receiver,
      'course.announcement',
      {
        title: {'en' => 'Course update'},
        text: 'This is a course announcement',
        course_title: 'Course title',
      }
    )
  end

  def newsletter
    title = 'Find your next course'
    image = Xikolo::S3.bucket_for(:news).object('news/seeds/mascot.png')
    markdown = <<~MARKDOWN
      ![](#{image.public_url})

      Whether you have ten minutes or a full afternoon, you can learn at your own pace.

      [Browse the course catalog](#{Xikolo.base_url.join('courses')})
    MARKDOWN

    disable_url = Xikolo.base_url.join('notification_user_settings/disable')
    NotificationService::NotificationMailer.notification(
      receiver,
      'news.announcement',
      {
        subject: title,
        title: {'en' => title},
        text: {'en' => markdown},
        test: true,
        disable_link_local: "#{disable_url}?key=announcement&hash=preview",
        disable_link_global: "#{disable_url}?key=global&hash=preview",
      }
    )
  end

  private

  def preview_unsubscribe_links(local_key: nil)
    url = Addressable::URI.parse(Xikolo.base_url.join('notification_user_settings/disable').to_s)
    url.query_values = {email: receiver.email, hash: 'preview', key: 'global'}

    links = {disable_link_global: url.to_s}
    if local_key
      url.query_values = url.query_values.merge('key' => local_key)
      links[:disable_link_local] = url.to_s
    end
    links
  end

  def receiver
    @receiver ||= NotificationService::Resources::Receiver.new({
      'id' => SecureRandom.uuid,
      'name' => 'Peer Previewer',
      'email' => 'previewer@example.de',
      'language' => 'en',
    })
  end
end
