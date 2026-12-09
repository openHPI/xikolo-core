# frozen_string_literal: true

# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rake db:seed (or created alongside the db with db:setup).
#
# Examples:
#
#   cities = City.create([{ name: 'Chicago' }, { name: 'Copenhagen' }])
#   Mayor.create(name: 'Emanuel', city: cities.first)

##### Channels #####

channel1 = CourseService::Channel.create!(
  id: '00000001-3300-5555-9999-000000000001',
  code: 'discover-computer-science',
  title_translations: {'en' => 'Explore computer science', 'de' => 'Entdecke die Informatik'},
  public: true,
  archived: false,
  position: 1
)

channel2 = CourseService::Channel.create!(
  id: '00000001-3300-5555-9999-000000000002',
  code: 'start-coding',
  title_translations: {'en' => 'Turn your ideas into code', 'de' => 'Von der Idee zum Code'},
  public: true,
  archived: false,
  position: 2,
  subtitle: {
    'en' => 'Take your first steps in programming and discover how ideas become working code.',
    'de' => 'Mach deine ersten Schritte im Programmieren und entdecke, wie aus Ideen funktionierender Code wird.',
  },
  description: {
    'en' => <<~TEXT,
      Every app starts with an idea. But how do you explain that idea to a computer? Explore how programs use
      instructions, decisions and repetition to turn a task into something you can run and try out yourself.

      You do not need to have your next big project planned out. Start with a topic that makes you curious,
      experiment with small examples and see what happens when you change the code. Mistakes are part of the
      process: finding out why something does not work can teach you just as much as getting it right.

      Use this channel to find your starting point and build confidence one step at a time. As you explore,
      think about something you would like to create: a game, a useful tool or a solution to an everyday problem.
    TEXT
    'de' => <<~TEXT,
      Jede App beginnt mit einer Idee. Aber wie erklärst du diese Idee einem Computer? Entdecke, wie Programme
      mit Anweisungen, Entscheidungen und Wiederholungen aus einer Aufgabe etwas machen, das du selbst
      ausführen und ausprobieren kannst.

      Du brauchst noch keinen Plan für dein nächstes großes Projekt. Starte mit einem Thema, das dich neugierig
      macht, experimentiere mit kleinen Beispielen und schau, was passiert, wenn du den Code veränderst.
      Fehler gehören dazu: Herauszufinden, warum etwas nicht funktioniert, kann dir genauso viel zeigen wie
      ein Versuch, bei dem alles klappt.

      Finde in dieser Themenwelt deinen Einstieg und werde Schritt für Schritt sicherer. Überlege beim
      Ausprobieren, was du selbst entwickeln möchtest: ein Spiel, ein nützliches Werkzeug oder eine Lösung
      für ein Problem aus deinem Alltag.
    TEXT
  }
)

channel_visual = Rails.root.join('app/assets/images/defaults/course.png').open('rb') do |file|
  Xikolo::S3.bucket_for(:course).put_object(
    key: 'channels/study-at-hpi/stage_visual.png',
    body: file,
    acl: 'public-read',
    content_type: 'image/png'
  )
end

channel_logo = Rails.root.join('db/seeds/development/60_course/duck-labs-logo.png').open('rb') do |file|
  Xikolo::S3.bucket_for(:course).put_object(
    key: 'channels/study-at-hpi/duck-labs-logo.png',
    body: file,
    acl: 'public-read',
    content_type: 'image/png'
  )
end

channel3 = CourseService::Channel.create!(
  id: '00000001-3300-5555-9999-000000000003',
  code: 'study-at-hpi',
  title_translations: {'en' => 'Study computer science at HPI', 'de' => 'Informatik studieren am HPI'},
  public: true,
  archived: false,
  position: 3,
  subtitle: {
    'en' => 'Explore computer science and consider whether studying at HPI could be your next step.',
    'de' => 'Entdecke die Informatik um herauszufinden, ob ein Studium am HPI dein nächster Schritt sein könnte.',
  },
  description: {
    'en' => <<~TEXT,
      Computer science is about more than writing code. It is also about understanding problems, developing
      ideas and exploring how technology can help people. If you enjoy asking how things work or imagining
      how they could work better, there is plenty to discover.

      The courses in this channel give you a place to start exploring. Choose a topic that interests you,
      try the exercises and take time to work through questions that challenge you. You do not need to know
      which area you want to focus on yet: exploring different topics can help you find out what excites you.

      Use these first experiences to think about your next step. Which questions would you like to explore
      further? What would you like to build or change? Bring that curiosity with you as you find out more
      about studying computer science at HPI.
    TEXT
    'de' => <<~TEXT,
      Informatik ist mehr als Code zu schreiben. Es geht auch darum, Probleme zu verstehen, Ideen zu entwickeln
      und zu erkunden, wie Technik Menschen helfen kann. Wenn du gerne fragst, wie etwas funktioniert oder
      wie es besser gehen könnte, gibt es hier viel zu entdecken.

      Die Kurse in dieser Themenwelt geben dir einen Ausgangspunkt zum Erkunden. Wähle ein Thema, das dich
      interessiert, probiere die Aufgaben aus und nimm dir Zeit für Fragen, die dich herausfordern. Du musst
      noch nicht wissen, worauf du dich spezialisieren möchtest: Verschiedene Themen auszuprobieren kann dir
      helfen herauszufinden, was dich begeistert.

      Nutze diese ersten Erfahrungen, um über deinen nächsten Schritt nachzudenken. Welche Fragen möchtest du
      weiterverfolgen? Was würdest du gerne entwickeln oder verändern? Nimm diese Neugier mit, wenn du dich
      näher mit einem Informatikstudium am HPI beschäftigst.
    TEXT
  },
  stage_visual_uri: channel_visual.storage_uri,
  logo_uri: channel_logo.storage_uri
)

##### Categories #####

topic = CourseService::Cluster.create! id: 'topic', translations: {'en' => 'Topics', 'de' => 'Themen'}
topic.classifiers.create! title: 'Databases', translations: {'en' => 'Databases', 'de' => 'Datenbanken'}, position: 1
topic.classifiers.create! title: 'Fundamentals', translations: {'en' => 'Fundamentals', 'de' => 'Grundlagen'}, position: 2
topic.classifiers.create! title: 'Internet', translations: {'en' => 'Internet', 'de' => 'Internet'}, position: 3
topic.classifiers.create! title: 'Programming', translations: {'en' => 'Programming', 'de' => 'Programmierung'}, position: 4

level = CourseService::Cluster.create! id: 'level', translations: {'en' => 'Level', 'de' => 'Niveau'}
level.classifiers.create! title: 'Beginner', translations: {'en' => 'Beginner', 'de' => 'Anfänger'}, position: 1
level.classifiers.create! title: 'Intermediate', translations: {'en' => 'Intermediate', 'de' => 'Fortgeschritten'}, position: 2
level.classifiers.create! title: 'Expert', translations: {'en' => 'Expert', 'de' => 'Experten'}, position: 3

reporting = CourseService::Cluster.create! id: 'reporting', translations: {'en' => 'Reporting', 'de' => 'Reporting'}, visible: false
reporting.classifiers.create! title: 'dashboard', translations: {'en' => 'Dashboard', 'de' => 'Dashboard'}, position: 1

##### Courses #####

context_uuid = '81e01000-%d-4444-a%03d-0000000%05d'

teacher = CourseService::Teacher.create!(
  name: 'Grandmaster Yoda',
  description: {en: 'He is a teacher', de: 'Er ist ein Lehrer'}
)

courses = []
courses << CourseService::Course::Create.call(
  id: '00000001-3300-4444-9999-000000000001',
  title: 'Cloud und Virtualisierung',
  course_code: 'cloud2013',
  context_id: format(context_uuid, 3100, 2, 1),
  description: <<~DESCRIPTION.squish,
    Eine breit akzeptierte Definition des Begriffs Cloud Computing gibt es bis
    heute nicht. Allerdings können die grundlegenden Eigenschaften wie folgt
    zusammengefasst werden: Cloud Computing nutzt Virtualisierung und das Internet
    zur dynamischen Bereitstellung von IT-Ressourcen. Dabei kann es sich um
    IT-Infrastruktur, Plattformen oder Anwendungen aller Art handeln. Cloud
    Computing bezeichnet also sowohl Anwendungen, welche als Dienste über das
    Internet angeboten werden, als auch die Hard- und Software, die in
    Rechenzentren zu deren Bereitstellung benötigt werden. Die Abrechnung erfolgt
    dabei stets nach Verbrauch.
  DESCRIPTION
  abstract: <<~ABSTRACT.squish,
    In dem Kurs Cloud und Visualisierung lernen Sie so einiges. Das Web –
    eigentlich nichts anderes als ein einfacher Informationsdienst im Internet
    – hat eine ganz neue digitale Welt entstehen lassen, die eng verwoben mit
    unserer realen Welt früher Unvorstellbares möglich macht: sekundenschnelle
    Kommunikation über Kontinente, Filme auf dem Smartphone anschauen, mit
    Partnern in entfernten Ländern spielen oder Fotos anschauen oder vom Sofa
    aus einkaufen und Bankgeschäfte tätigen…
  ABSTRACT
  start_date: Date.yesterday - 60,
  end_date: Date.yesterday,
  published: true,
  lang: 'de',
  classifiers: {topic: %w[Internet], level: %w[Advanced]},
  channels: [channel1],
  teacher_ids: [teacher.id],
  placement: %w[Open4All Archive]
).tap do |c|
  c.offers.create!
end

courses << CourseService::Course::Create.call(
  id: '00000001-3300-4444-9999-000000000002',
  title: 'Geovisualisierung',
  course_code: 'geo2013',
  context_id: format(context_uuid, 3100, 2, 2),
  description: <<~DESCRIPTION.squish,
    Die Vorlesung vermittelt Konzepte und Techniken der Visualisierung
    raumbezogener Daten. Im Mittelpunkt stehen dabei die Modellierung,
    Prozessierung, Visualisierung und Verteilung von raumbezogenen Informationen
    mit Hilfe virtueller 3D-Stadtmodelle und 3D-Landschaftsmodelle.
  DESCRIPTION
  abstract: <<~ABSTRACT.squish,
    Die Vorlesung vermittelt Konzepte und Techniken der Visualisierung
    raumbezogener Daten.
  ABSTRACT
  start_date: Date.yesterday - 60,
  end_date: Date.tomorrow,
  published: true,
  lang: 'de',
  classifiers: {topic: %w[Programming], level: %w[Advanced]},
  channels: [channel1, channel2],
  placement: ['Open4All'],
  learning_goals: [
    'Build an autonomously operating Submarine', 'Ride a Dinosaur', 'Find inner Peace'
  ]
)

courses << CourseService::Course::Create.call(
  id: '00000001-3300-4444-9999-000000000003',
  title: 'Trends and Concepts in the Software Industry',
  course_code: 'trend2013',
  context_id: format(context_uuid, 3100, 2, 3),
  description: <<~DESCRIPTION.squish,
    The focus of this lecture is on enterprise applications, especially with
    regards to in-memory databases and a programming model for enterprise
    applications. The lecture will largely be based on the new In-Memory Data
    Management book by Prof. Hasso Plattner, which will be given for free to all
    enrolled students at V-2.11 (Andrea Lange). Students can pick up their copy
    once the enrollment date (Belegungsfrist) has passed. The latest enrollment
    date for this lecture is April 30th, 2013.
  DESCRIPTION
  abstract: <<~ABSTRACT.squish,
    This is another short abstract about Trends and Concepts in the Software
    Industry
  ABSTRACT
  start_date: Date.yesterday - 30,
  end_date: Date.tomorrow + 30,
  published: true,
  lang: 'en',
  classifiers: {topic: %w[Fundamentals], level: %w[Beginner]},
  channels: [channel2],
  placement: ['Open4All']
)

courses << CourseService::Course::Create.call(
  id: '00000001-3300-4444-9999-000000000004',
  title: 'Data Profiling and Data Cleansing',
  course_code: 'data-cleansing2013',
  context_id: format(context_uuid, 3100, 2, 4),
  description: <<~DESCRIPTION.squish,
    According to Wikipedia, data profiling is the process of examining the
    data available in an existing data source [...] and collecting statistics
    and information about that data. It encompasses a vast array of methods to
    examine data sets and produce metadata. Among the simpler results are
    statistics, such as the number of null values and distinct values in a
    column, its data type, or the most frequent patterns of its data values.
    Metadata that are more difficult to compute usually involve multiple
    columns, such as inclusion dependencies or functional dependencies between
    columns. More advanced techniques detect approximate properties or
    conditional properties of the data set at hand. The first part of the
    lecture examines efficient detection methods for these properties.
  DESCRIPTION
  abstract: <<~ABSTRACT.squish,
    This is another short abstract about Data Profiling and Data Cleansing
  ABSTRACT
  start_date: Time.zone.today,
  end_date: Date.tomorrow + 60,
  published: false,
  lang: 'en',
  classifiers: {topic: %w[Databases], level: %w[Expert]},
  channels: [channel3],
  placement: ['Open4All']
)

courses << CourseService::Course::Create.call(
  id: '00000001-3300-4444-9999-000000000005',
  title: 'Software Profiling',
  course_code: 'sw-profiling2013',
  context_id: format(context_uuid, 3100, 2, 5),
  description: <<~DESCRIPTION.squish,
    Software profiling is an established technique for the dynamic analysis of
    running programs. It supports the software developer or product maintainer
    in understanding code execution paths, resource consumption behavior and
    communication patterns. Software profiling typically does not demand
    access to the source code of the application at measurement time, which
    makes it perfectly usable in production environments and distributed
    (cloud) systems.
  DESCRIPTION
  abstract: <<~ABSTRACT.squish,
    This course addresses all people intered in Software Profiling.
  ABSTRACT
  start_date: Date.tomorrow,
  end_date: Date.tomorrow + 62,
  published: false,
  lang: 'en',
  classifiers: {topic: %w[Programming], level: %w[Beginner]},
  channels: [channel2],
  placement: ['Open4All']
)

courses << CourseService::Course::Create.call(
  id: '00000001-3300-4444-9999-000000000006',
  title: 'Software Profiling Future',
  course_code: 'sw-profiling2015',
  context_id: format(context_uuid, 3100, 2, 6),
  description: <<~DESCRIPTION.squish,
    Software profiling is an established technique for the dynamic analysis of
    running programs. It supports the software developer or product maintainer
    in understanding code execution paths, resource consumption behavior and
    communication patterns. Software profiling typically does not demand
    access to the source code of the application at measurement time, which
    makes it perfectly usable in production environments and distributed
    (cloud) systems.
  DESCRIPTION
  abstract: <<~ABSTRACT.squish,
    This course addresses all people interested in Software Profiling.
  ABSTRACT
  start_date: Date.tomorrow + 600,
  end_date: Date.tomorrow + 662,
  published: true,
  lang: 'en',
  classifiers: {topic: %w[Programming], level: %w[Beginner]},
  channels: [channel3],
  placement: ['Open4All']
)

courses << CourseService::Course::Create.call(
  id: '00000001-3300-4444-9999-000000000007',
  title: 'Hidden Course',
  course_code: 'hidden',
  context_id: format(context_uuid, 3100, 2, 7),
  description: <<~DESCRIPTION.squish,
    Software profiling is an established technique for the dynamic analysis of
    running programs. It supports the software developer or product maintainer
    in understanding code execution paths, resource consumption behavior and
    communication patterns. Software profiling typically does not demand
    access to the source code of the application at measurement time, which
    makes it perfectly usable in production environments and distributed
    (cloud) systems.
  DESCRIPTION
  abstract: <<~ABSTRACT.squish,
    This course is hidden.
  ABSTRACT
  start_date: Date.tomorrow + 600,
  end_date: Date.tomorrow + 662,
  published: true,
  placement: [],
  lang: 'en',
  classifiers: {topic: %w[Fundamentals], level: %w[Junior]},
  channels: [channel3]
)

archive_course = CourseService::Course::Create.call(
  title: 'Databases: Query Design',
  course_code: 'archive-demo-databases-query-design',
  description: 'Learn how to write and structure queries for relational databases.',
  abstract: 'An introduction to relational database queries.',
  lang: 'en',
  published: true,
  placement: ['Archive']
)
archive_course.create_node!

##### Enrollments #####

# ensure at least 200 user accounts has been seeded too

# there was some mistake with matching enrollments to users (the users specified here did not exist)
# if this fix causes any trouble, please fix the seeds on your side
3.upto(199) do |i|
  CourseService::Enrollment::Create.call(
    format('00000001-3100-4444-9999-0000000%05d', i + 100),
    courses[0]
  )
end

CourseService::Enrollment::Create.call(
  '00000001-3100-4444-9999-000000000001',
  courses[0]
)

CourseService::Enrollment::Create.call(
  '00000001-3100-4444-9999-000000000002',
  courses[0]
)

CourseService::Enrollment::Create.call(
  '00000001-3100-4444-9999-000000000002',
  courses[1]
)

CourseService::Enrollment::Create.call(
  '00000001-3100-4444-9999-000000000003',
  courses[0]
)

CourseService::Enrollment::Create.call(
  '00000001-3100-4444-9999-000000000003',
  courses[1]
)

CourseService::Enrollment::Create.call(
  '00000001-3100-4444-9999-000000000003',
  courses[2]
)

##### Sections #####
## IMPORTANT!: Ids of sections and video items are referenced in pinboard service.
## If you add or change a section or video add tag with new id as name in pinboard seed
## If you don't, tests will fail.

introduction_section = CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000001',
  title: 'Introduction',
  description: 'A first insight in the topic.',
  start_date: 1.day.ago,
  end_date: 1.day.from_now,
  published: true,
  course: courses[0],
  position: 1
)

definitions_section = CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000002',
  title: 'Definitions',
  description: 'Explanation of important terms.',
  start_date: 1.day.ago,
  end_date: 1.day.from_now,
  published: true,
  course: courses[0],
  position: 2
)

CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000003',
  title: 'Published but in future',
  description: 'Explanation of important terms.',
  start_date: 1.day.from_now,
  end_date: 10.days.from_now,
  published: true,
  course: courses[0],
  position: 3
)

CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000004',
  title: 'Published and expired',
  description: 'Explanation of important terms.',
  start_date: 10.days.ago,
  end_date: 1.day.ago,
  published: true,
  course: courses[0],
  position: 4
)

CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000005',
  title: 'Not Published and in future',
  description: 'Explanation of important terms.',
  start_date: 1.day.from_now,
  end_date: 10.days.from_now,
  published: false,
  course: courses[0],
  position: 5
)

CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000006',
  title: 'Not Published',
  description: 'Explanation of important terms.',
  start_date: 1.day.ago,
  end_date: 10.days.from_now,
  published: false,
  course: courses[0],
  position: 6
)

final_exam_section = CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000009',
  title: 'Final Exam',
  description: 'The final exam of this course.',
  start_date: 1.day.ago,
  end_date: 10.days.from_now,
  published: true,
  course: courses[0],
  position: 7
)

introduction2_section = CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000007',
  title: 'Introduction',
  description: 'A first insight in the topic.',
  start_date: 2.days.ago,
  end_date: 7.days.from_now,
  published: true,
  course: courses[1],
  position: 1
)

CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000008',
  title: 'Definitions',
  description: 'Explanation of important terms.',
  start_date: 2.days.from_now,
  end_date: 5.days.from_now,
  published: true,
  course: courses[1],
  position: 2
)

specialization_section = CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000012',
  title: 'Specializations',
  description: 'Deep dive into different specialized tocpics',
  start_date: 2.days.ago,
  end_date: 14.days.from_now,
  published: true,
  course: courses[1],
  alternative_state: 'parent',
  position: 3
)

spec_section_alt1 = CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000010',
  title: 'Urban Planning',
  description: 'Both planners and the general public can use geovisualization to explore real-world environments and model ‘what if’ scenarios based on spatio-temporal data.',
  start_date: 2.days.ago,
  end_date: 14.days.from_now,
  published: true,
  course: courses[1],
  alternative_state: 'child',
  parent_id: specialization_section.id,
  position: 3
)

spec_section_alt2 = CourseService::Section.create!(
  id: '00000002-3100-4444-9999-000000000011',
  title: 'Environmental Studies',
  description: 'Geovisualization tools provide multiple stakeholders with the ability to make balanced environmental decisions by taking into account the “the complex interacting factors that should be taken into account when studying environmental changes”',
  start_date: 2.days.ago,
  end_date: 14.days.from_now,
  published: true,
  course: courses[1],
  alternative_state: 'child',
  parent_id: specialization_section.id,
  position: 3
)

##### Items #####
richtext = CourseService::Richtext.create!(
  course_id: introduction_section.course_id,
  text: <<~TEXT
    An h1 header
    ============

    Paragraphs are separated by a blank line.

    2nd paragraph. *Italic*, **bold**, `monospace`. Itemized lists
    look like:

      * this one
      * that one
      * the other one

    Note that --- not considering the asterisk --- the actual text
    content starts at 4-columns in.

    > Block quotes are
    > written like so.
    >
    > They can span multiple paragraphs,
    > if you like.

    Use 3 dashes for an em-dash. Use 2 dashes for ranges (ex. it's all in
    chapters 12--14). Three dots ... will be converted to an ellipsis.



    An h2 header
    ------------

    Here's a numbered list:

                                                                                                                  1. first item
    2. second item
    3. third item

    Note again how the actual text starts at 4 columns in (4 characters
    from the left side). Here's a code sample:

        # Let me re-iterate ...
        for i in 1 .. 10 { do-something(i) }

    As you probably guessed, indented 4 spaces. By the way, instead of
    indenting the block, you can use delimited blocks, if you like:

    ~~~
    define foobar() {
        print 'Welcome to flavor country!';
    }
    ~~~

    (which makes copying & pasting easier). You can optionally mark the
    delimited block for Pandoc to syntax highlight it:

    ~~~python
    import time
    # Quick, count to ten!
    for i in range(10):
        # (but not *too* quick)
        time.sleep(0.5)
        print i
    ~~~



    ### An h3 header ###

    Now a nested list:

    1. First, get these ingredients:

          * carrots
          * celery
          * lentils

    2. Boil some water.

    3. Dump everything in the pot and follow
        this algorithm:

            find wooden spoon
            uncover pot
            stir
            cover pot
            balance wooden spoon precariously on pot handle
            wait 10 minutes
            goto first step (or shut off burner when done)

        Do not bump wooden spoon or it will fall.

    Notice again how text always lines up on 4-space indents (including
    that last line which continues item 3 above). Here's a link to [a
    website](http://foo.bar). Here's a link to a [local
    doc](local-doc.html). Here's a footnote [^1].

        [^1]: Footnote text goes here.

                                    Tables can look like this:

                                                              size  material      color
    ----  ------------  ------------
    9     leather       brown
    10    hemp canvas   natural
    11    glass         transparent

    Table: Shoes, their sizes, and what they're made of

    (The above is the caption for the table.) Here's a definition list:

                                                                                                              apples
    : Good for making applesauce.
        oranges
            : Citrus!
            tomatoes
            : There's no 'e' in tomatoe.

    Again, text is indented 4 spaces. (Alternately, put blank lines in
    between each of the above definition list lines to spread things
    out more.)

    Inline math equations go in like so: $\omega = d\phi / dt$. Display
    math should get its own line and be put in in double-dollarsigns:

    $$I = \int \rho R^{2} dV$$

    Done."
  TEXT
)

CourseService::Item.create!(
  title: 'De-emphasized Markdown Example',
  start_date: 10.days.ago,
  end_date: 14.days.from_now,
  content_type: 'CourseService::Richtext',
  content_id: richtext.id,
  section: introduction_section,
  deemphasized_in_nav: true,
  id: '00000003-3100-4444-9999-000000000001'
)

CourseService::Item.create!(
  title: 'Introduction Speech',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000001',
  section: introduction_section,
  id: '00000003-3100-4444-9999-000000000002'
)

CourseService::Item.create!(
  title: 'Welcome',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000004',
  section: introduction_section,
  id: '00000003-3100-4444-9999-000000000003'
)

richtext = CourseService::Richtext.create!(
  course_id: introduction_section.course_id,
  text: <<~TEXT
    An h1 header
    ============

    Paragraphs are separated by a blank line.

    2nd paragraph. *Italic*, **bold**, `monospace`. Itemized lists
    look like:

      * this one
      * that one
      * the other one

    Note that --- not considering the asterisk --- the actual text
    content starts at 4-columns in.

    > Block quotes are
    > written like so.
    >
    > They can span multiple paragraphs,
    > if you like.

    Use 3 dashes for an em-dash. Use 2 dashes for ranges (ex. it's all in
    chapters 12--14). Three dots ... will be converted to an ellipsis.



    An h2 header
    ------------

    Here's a numbered list:

                                                                                                                  1. first item
    2. second item
    3. third item

    Note again how the actual text starts at 4 columns in (4 characters
    from the left side). Here's a code sample:

        # Let me re-iterate ...
        for i in 1 .. 10 { do-something(i) }

    As you probably guessed, indented 4 spaces. By the way, instead of
    indenting the block, you can use delimited blocks, if you like:

    ~~~
    define foobar() {
        print 'Welcome to flavor country!';
    }
    ~~~

    (which makes copying & pasting easier). You can optionally mark the
    delimited block for Pandoc to syntax highlight it:

    ~~~python
    import time
    # Quick, count to ten!
    for i in range(10):
        # (but not *too* quick)
        time.sleep(0.5)
        print i
    ~~~



    ### An h3 header ###

    Now a nested list:

    1. First, get these ingredients:

          * carrots
          * celery
          * lentils

    2. Boil some water.

    3. Dump everything in the pot and follow
        this algorithm:

            find wooden spoon
            uncover pot
            stir
            cover pot
            balance wooden spoon precariously on pot handle
            wait 10 minutes
            goto first step (or shut off burner when done)

        Do not bump wooden spoon or it will fall.

    Notice again how text always lines up on 4-space indents (including
    that last line which continues item 3 above). Here's a link to [a
    website](http://foo.bar). Here's a link to a [local
    doc](local-doc.html). Here's a footnote [^1].

        [^1]: Footnote text goes here.

                                    Tables can look like this:

                                                              size  material      color
    ----  ------------  ------------
    9     leather       brown
    10    hemp canvas   natural
    11    glass         transparent

    Table: Shoes, their sizes, and what they're made of

    (The above is the caption for the table.) Here's a definition list:

                                                                                                              apples
    : Good for making applesauce.
        oranges
            : Citrus!
            tomatoes
            : There's no 'e' in tomatoe.

    Again, text is indented 4 spaces. (Alternately, put blank lines in
    between each of the above definition list lines to spread things
    out more.)

    Inline math equations go in like so: $\omega = d\phi / dt$. Display
    math should get its own line and be put in in double-dollarsigns:

    $$I = \int \rho R^{2} dV$$

    Done."
  TEXT
)

CourseService::Item.create!(
  title: 'Markdown Example',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'CourseService::Richtext',
  content_id: richtext.id,
  section: introduction_section,
  id: '00000003-3100-4444-9999-000000000004'
)

welcome_quiz_item = CourseService::Item.create!(
  title: 'Welcome Quiz',
  start_date: 2.days.ago,
  end_date: 3.years.from_now,
  content_type: 'QuizService::Quiz',
  exercise_type: 'selftest',
  content_id: '00000001-3800-4444-9999-000000000001',
  section: introduction_section,
  id: '00000003-3100-4444-9999-000000000005'
)

welcome_quiz = welcome_quiz_item.content
internet_question = welcome_quiz.questions.find_by!(position: 1)
www_question = welcome_quiz.questions.find_by!(position: 2)

submission = welcome_quiz.attempt!(AccountService::User.find('00000001-3100-4444-9999-000000000002'))
submission.update_submission!(
  answers: {
    internet_question.id => internet_question.answers.where(correct: true).ids,
    www_question.id => www_question.answers.find_by!(correct: true).id,
  },
  finalize: true
)

CourseService::Item.create!(
  title: 'Quiz with all question types',
  start_date: 2.days.ago,
  end_date: 3.years.from_now,
  content_type: 'QuizService::Quiz',
  exercise_type: 'selftest',
  content_id: '00000001-3800-4444-9999-000000000006',
  section: introduction_section,
  id: '00000003-3100-4444-9999-000000000027'
)

richtext = CourseService::Richtext.create!(
  course_id: introduction_section.course_id,
  text: <<~TEXT
    An h1 header
    ============

    Paragraphs are separated by a blank line.

    2nd paragraph. *Italic*, **bold**, `monospace`. Itemized lists
    look like:

      * this one
      * that one
      * the other one

    Note that --- not considering the asterisk --- the actual text
    content starts at 4-columns in.

    > Block quotes are
    > written like so.
    >
    > They can span multiple paragraphs,
    > if you like.

    Use 3 dashes for an em-dash. Use 2 dashes for ranges (ex. it's all in
    chapters 12--14). Three dots ... will be converted to an ellipsis.



    An h2 header
    ------------

    Here's a numbered list:

                                                                                                                  1. first item
    2. second item
    3. third item

    Note again how the actual text starts at 4 columns in (4 characters
    from the left side). Here's a code sample:

        # Let me re-iterate ...
        for i in 1 .. 10 { do-something(i) }

    As you probably guessed, indented 4 spaces. By the way, instead of
    indenting the block, you can use delimited blocks, if you like:

    ~~~
    define foobar() {
        print 'Welcome to flavor country!';
    }
    ~~~

    (which makes copying & pasting easier). You can optionally mark the
    delimited block for Pandoc to syntax highlight it:

    ~~~python
    import time
    # Quick, count to ten!
    for i in range(10):
        # (but not *too* quick)
        time.sleep(0.5)
        print i
    ~~~



    ### An h3 header ###

    Now a nested list:

    1. First, get these ingredients:

          * carrots
          * celery
          * lentils

    2. Boil some water.

    3. Dump everything in the pot and follow
        this algorithm:

            find wooden spoon
            uncover pot
            stir
            cover pot
            balance wooden spoon precariously on pot handle
            wait 10 minutes
            goto first step (or shut off burner when done)

        Do not bump wooden spoon or it will fall.

    Notice again how text always lines up on 4-space indents (including
    that last line which continues item 3 above). Here's a link to [a
    website](http://foo.bar). Here's a link to a [local
    doc](local-doc.html). Here's a footnote [^1].

        [^1]: Footnote text goes here.

                                    Tables can look like this:

                                                              size  material      color
    ----  ------------  ------------
    9     leather       brown
    10    hemp canvas   natural
    11    glass         transparent

    Table: Shoes, their sizes, and what they're made of

    (The above is the caption for the table.) Here's a definition list:

                                                                                                              apples
    : Good for making applesauce.
        oranges
            : Citrus!
            tomatoes
            : There's no 'e' in tomatoe.

    Again, text is indented 4 spaces. (Alternately, put blank lines in
    between each of the above definition list lines to spread things
    out more.)

    Inline math equations go in like so: $\omega = d\phi / dt$. Display
    math should get its own line and be put in in double-dollarsigns:

    $$I = \int \rho R^{2} dV$$

    Done.
  TEXT
)

CourseService::Item.create!(
  title: 'Markdown Example in future',
  start_date: 2.days.from_now,
  end_date: 5.days.from_now,
  content_type: 'CourseService::Richtext',
  content_id: richtext.id,
  section: introduction_section,
  id: '00000003-3100-4444-9999-000000000006'
)

CourseService::Item.create!(
  title: 'Introduction in Definitions',
  start_date: 2.days.from_now,
  end_date: 5.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000001',
  section: definitions_section,
  id: '00000003-3100-4444-9999-000000000007'
)

CourseService::Item.create!(
  title: 'Definitions Quiz',
  start_date: 2.days.from_now,
  end_date: 5.days.from_now,
  content_type: 'QuizService::Quiz',
  exercise_type: 'selftest',
  content_id: '00000001-3800-4444-9999-000000000002',
  section: definitions_section,
  id: '00000003-3100-4444-9999-000000000008'
)

CourseService::Item.create!(
  title: 'Homework',
  start_date: 2.days.ago,
  content_type: 'QuizService::Quiz',
  exercise_type: 'main',
  content_id: '00000001-3800-4444-9999-000000000004',
  section: definitions_section,
  id: '00000003-3100-4444-9999-000000000015'
)

CourseService::Item.create!(
  title: 'Introduction Speech for Geo',
  start_date: 2.days.ago,
  end_date: 7.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000003',
  section: introduction2_section,
  open_mode: true,
  id: '00000003-3100-4444-9999-000000000009'
)

CourseService::Item.create!(
  title: 'Welcome to Geo',
  start_date: 2.days.ago,
  end_date: 7.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000004',
  section: introduction2_section,
  id: '00000003-3100-4444-9999-000000000010'
)

cmi5_package = Rails.root.join('spec/fixtures/files/dummy_cmi5_exercise.zip')
cmi5_item = Cmi5::Item.new(
  id: '00000001-3900-4444-9999-000000000001'
)

cmi5_package.open do |package|
  cmi5_item.package.attach(
    io: package,
    filename: cmi5_package.basename.to_s,
    content_type: 'application/zip'
  )
  cmi5_item.save!
end

Cmi5ItemUnzipJob.perform_now(cmi5_item)

CourseService::Item.create!(
  title: 'Fit2Study CMI5 Exercise',
  start_date: 2.days.ago,
  content_type: 'Cmi5::Item',
  content_id: cmi5_item.id,
  section: introduction2_section,
  exercise_type: 'selftest',
  max_dpoints: 100,
  id: '00000003-3100-4444-9999-000000000021'
)

CourseService::Item.create!(
  title: 'Yet another dual stream video',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000005',
  section: definitions_section,
  id: '00000003-3100-4444-9999-000000000011'
)

CourseService::Item.create!(
  title: 'Welcome Survey',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'QuizService::Quiz',
  exercise_type: 'survey',
  content_id: '00000001-3800-4444-9999-000000000003',
  section: introduction_section,
  id: '00000003-3100-4444-9999-000000000014',
  position: 1
)

CourseService::Item.create!(
  title: 'Final Exam',
  start_date: 2.days.ago,
  end_date: 3.years.from_now,
  content_type: 'QuizService::Quiz',
  exercise_type: 'main',
  content_id: '00000001-3800-4444-9999-000000000005',
  section: final_exam_section,
  id: '00000003-3100-4444-9999-000000000016',
  position: 1
)

1.upto(30) do |i|
  richtext = CourseService::Richtext.create!(
    course_id: introduction_section.course_id,
    text: <<~TEXT
      An h1 header
      ============

      Paragraphs are separated by a blank line.

      2nd paragraph. *Italic*, **bold**, `monospace`. Itemized lists
      look like:

        * this one
        * that one
        * the other one

      Note that --- not considering the asterisk --- the actual text
      content starts at 4-columns in.

      > Block quotes are
      > written like so.
      >
      > They can span multiple paragraphs,
      > if you like.

      Use 3 dashes for an em-dash. Use 2 dashes for ranges (ex. it's all in
      chapters 12--14). Three dots ... will be converted to an ellipsis.



      An h2 header
      ------------

      Here's a numbered list:

                                                                                                                    1. first item
      2. second item
      3. third item

      Note again how the actual text starts at 4 columns in (4 characters
      from the left side). Here's a code sample:

          # Let me re-iterate ...
          for i in 1 .. 10 { do-something(i) }

      As you probably guessed, indented 4 spaces. By the way, instead of
      indenting the block, you can use delimited blocks, if you like:

      ~~~
      define foobar() {
          print 'Welcome to flavor country!';
      }
      ~~~

      (which makes copying & pasting easier). You can optionally mark the
      delimited block for Pandoc to syntax highlight it:

      ~~~python
      import time
      # Quick, count to ten!
      for i in range(10):
          # (but not *too* quick)
          time.sleep(0.5)
          print i
      ~~~



      ### An h3 header ###

      Now a nested list:

      1. First, get these ingredients:

            * carrots
            * celery
            * lentils

      2. Boil some water.

      3. Dump everything in the pot and follow
          this algorithm:

              find wooden spoon
              uncover pot
              stir
              cover pot
              balance wooden spoon precariously on pot handle
              wait 10 minutes
              goto first step (or shut off burner when done)

          Do not bump wooden spoon or it will fall.

      Notice again how text always lines up on 4-space indents (including
      that last line which continues item 3 above). Here's a link to [a
      website](http://foo.bar). Here's a link to a [local
      doc](local-doc.html). Here's a footnote [^1].

          [^1]: Footnote text goes here.

                                      Tables can look like this:

                                                                size  material      color
      ----  ------------  ------------
      9     leather       brown
      10    hemp canvas   natural
      11    glass         transparent

      Table: Shoes, their sizes, and what they're made of

      (The above is the caption for the table.) Here's a definition list:

                                                                                                                apples
      : Good for making applesauce.
          oranges
              : Citrus!
              tomatoes
              : There's no 'e' in tomatoe.

      Again, text is indented 4 spaces. (Alternately, put blank lines in
      between each of the above definition list lines to spread things
      out more.)

      Inline math equations go in like so: $\omega = d\phi / dt$. Display
      math should get its own line and be put in in double-dollarsigns:

      $$I = \int \rho R^{2} dV$$

      Done.
    TEXT
  )

  CourseService::Item.create!(
    title: format('Markdown Test %05d', i),
    content_type: 'CourseService::Richtext',
    content_id: richtext.id,
    section: introduction_section
  )
end

CourseService::Item.create!(
  title: 'Welcome to Urban Planning',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000004',
  section: spec_section_alt1,
  id: '00000003-3100-4444-9999-000000000017'
)

CourseService::Item.create!(
  title: 'Welcome to Environmental Studies',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'Video::Video',
  content_id: '00000001-3600-4444-9999-000000000004',
  section: spec_section_alt2,
  id: '00000003-3100-4444-9999-000000000018'
)

CourseService::Item.create!(
  title: 'Urban Planning Quiz',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'QuizService::Quiz',
  exercise_type: 'main',
  content_id: '00000001-3800-4444-9999-000000000001',
  section: spec_section_alt1,
  id: '00000003-3100-4444-9999-000000000019',
  max_dpoints: 60
)

CourseService::Item.create!(
  title: 'Environmental Studies Quiz',
  start_date: 2.days.ago,
  end_date: 5.days.from_now,
  content_type: 'QuizService::Quiz',
  exercise_type: 'main',
  content_id: '00000001-3800-4444-9999-000000000004',
  section: spec_section_alt2,
  id: '00000003-3100-4444-9999-000000000020',
  max_dpoints: 30
)
