def describe_school_link(school_link)
  link_type = Colourize.text(school_link.link_type, :blue)
  from_urn = Colourize.text(school_link.from_gias_school.urn, :yellow)
  to_urn = Colourize.text(school_link.to_gias_school.urn, :yellow)
  print_seed_info("🔗 #{link_type}: #{school_link.from_gias_school.name} (#{from_urn}) -> #{school_link.to_gias_school.name} (#{to_urn})", indent: 2)
end

def describe_mentorship_period(mp)
  mentor_name = Colourize.text("#{mp.mentor.teacher.trs_first_name} #{mp.mentor.teacher.trs_last_name}", :blue)
  ect_name = Colourize.text("#{mp.mentee.teacher.trs_first_name} #{mp.mentee.teacher.trs_last_name}", :yellow)

  print_seed_info("#{mentor_name} mentoring #{ect_name} at #{mp.mentor.school.gias_school.name}", indent: 2)
end

def teacher(...) = TeacherHistories::TeacherBuilder.teacher(...)

@teacher_names = File.readlines(Rails.root.join("lib/trs/fake_api_names.csv"), chomp: true).shuffle.each

SCENARIOS = [
  {
    name: "Overlap",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :successor,
        started_on: "2026-03-01",
        finished_on: "2026-06-30"
      }
    ]
  },
  {
    name: "Adjacent",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :successor,
        started_on: "2026-04-01",
        finished_on: "2026-06-30"
      }
    ]
  },
  {
    name: "Gap",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :successor,
        started_on: "2026-04-02",
        finished_on: "2026-06-30"
      }
    ]
  },
  {
    name: "Transitive",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :successor,
        started_on: "2026-03-01",
        finished_on: "2026-11-30"
      },
      {
        school: :predecessor,
        started_on: "2026-11-01",
        finished_on: "2026-12-31"
      }
    ]
  },
  {
    name: "Separate",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :successor,
        started_on: "2026-03-01",
        finished_on: "2026-11-30"
      },
      {
        school: :predecessor,
        started_on: "2026-12-15",
        finished_on: "2026-12-31"
      }
    ]
  },
  {
    name: "TwoSeparate",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :successor,
        started_on: "2026-03-15",
        finished_on: "2026-06-30"
      },
      {
        school: :predecessor,
        started_on: "2026-07-15",
        finished_on: "2026-09-30"
      },
      {
        school: :successor,
        started_on: "2026-09-01",
        finished_on: "2026-12-31"
      }
    ]
  },
  {
    name: "Ongoing",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: nil
      },
      {
        school: :successor,
        started_on: "2026-04-01",
        finished_on: "2026-06-30"
      }
    ]
  },
  {
    name: "Predecessor",
    periods: [
      {
        school: :predecessor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :predecessor,
        started_on: "2026-04-02",
        finished_on: "2026-06-30"
      }
    ]
  },
  {
    name: "Successor",
    periods: [
      {
        school: :successor,
        started_on: "2026-01-01",
        finished_on: "2026-03-31"
      },
      {
        school: :successor,
        started_on: "2026-04-01",
        finished_on: "2026-06-30"
      }
    ]
  }
].freeze

def populate_school(gias_school, lead_provider, counter = 0)
  school = gias_school.school
  closed_on = gias_school.closed_on || Date.current

  rp2025 = ContractPeriod.find_by!(year: 2025)
  rp2026 = ContractPeriod.find_by!(year: 2026)
  ucl = LeadProvider.find_by!(name: "UCL Institute of Education")

  delivery_partner = DeliveryPartner.find_by!(name: "Artisan Education Group")

  [rp2025, rp2026].each do |contract_period|
    framework_agreement = FrameworkAgreement.find_by!(lead_provider:, contract_period:)
    lead_provider_delivery_partnership = LeadProviderDeliveryPartnership.find_or_create_by!(framework_agreement:, delivery_partner:)
    SchoolPartnership.find_or_create_by!(school:, lead_provider_delivery_partnership:)
  end

  start_dates = ["2025-09-05", "2025-12-05", 1.week.from_now.to_date.to_s]
  contract_periods = [2025, 2025, 2026]
  finished_dates = [closed_on - 1.day, nil, nil]

  mentees = []
  mentors = []

  3.times do |i|
    start_date = start_dates[i]
    contract_period = contract_periods[i]
    mentees << teacher(8_000_000 + counter, @teacher_names.next) do
      counter += 1
      ect_at_school_period(school, start_date) do
        training_period(lead_provider, contract_period, start_date) do
          if Date.parse(start_date) < Date.current && lead_provider == ucl
            declaration("started", start_date, :paid)
          end
        end
      end
    end

    mentors << teacher(8_000_000 + counter, @teacher_names.next) do
      counter += 1
      mentor_at_school_period(school, start_date) do
        training_period(lead_provider, contract_period, start_date) do
          if Date.parse(start_date) < Date.current && lead_provider == ucl
            declaration("started", start_date, :paid)
          end
        end
      end
    end
  end

  (0..2).each do |i|
    mentee = mentees[i].ect_at_school_periods.first
    mentor = mentors[i].mentor_at_school_periods.first
    finished_on = finished_dates[i]

    create_mentorship(mentee:, mentor:, finished_on:)

    if finished_on
      mentor.update!(reported_leaving_by_school: school)
      mentee.update!(reported_leaving_by_school: school)
    end
  end

  counter
end

def overlap_scenarios(predecessor_school:, successor_school:, lead_provider:, counter:)
  schools = {
    predecessor: predecessor_school.school,
    successor: successor_school.school
  }

  ucl = LeadProvider.find_by!(name: "UCL Institute of Education")

  SCENARIOS.each do |scenario|
    print_seed_info("🧪 #{Colourize.text(scenario[:name], :blue)}", indent: 2)

    counter += 1
    mentor_trn = 8_000_000 + counter
    mentees_to_create = []
    mentor_teacher = teacher(mentor_trn, "#{scenario[:name]} Mentor") do
      scenario[:periods].each_with_index do |period, index|
        school_key = period[:school]
        school = schools[school_key]
        started_on = period[:started_on]
        finished_on = period[:finished_on]
        date_range = finished_on.present? ? "#{started_on}->#{finished_on}" : started_on
        valid_period_for_mentor_training = index.zero? && (school_key == :predecessor)

        mentor_at_school_period(school, date_range) do
          if valid_period_for_mentor_training
            training_period(lead_provider, 2025, date_range)
          end
        end

        next unless school_key == :predecessor

        counter += 1
        mentee = { trn: 8_000_000 + counter, name: "#{scenario[:name]}#{index} Mentee", school:, started_on:, date_range: }
        mentees_to_create << mentee
      end
    end

    mentees_to_create.each do |attributes|
      mentee_teacher = teacher(attributes[:trn], attributes[:name]) do
        ect_at_school_period(attributes[:school], attributes[:date_range]) do
          training_period(lead_provider, 2025, attributes[:date_range]) do
            if Date.parse(attributes[:started_on]) < Date.current && lead_provider == ucl
              declaration("started", attributes[:started_on], :paid)
            end
          end
        end
      end

      mentee = mentee_teacher.ect_at_school_periods.find_by!(
        school: attributes[:school],
        started_on: attributes[:started_on]
      )

      mentor = mentor_teacher.mentor_at_school_periods.find_by!(
        school: attributes[:school],
        started_on: attributes[:started_on]
      )

      create_mentorship(mentee:, mentor:, finished_on: attributes[:finished_on])
    end
  end

  counter
end

def create_mentorship(mentee:, mentor:, finished_on:)
  started_on = [mentee.started_on, mentor.started_on].max

  attributes = { mentee:, mentor:, started_on:, finished_on: }.compact

  FactoryBot.create(:mentorship_period, **attributes).tap do |mentorship|
    describe_mentorship_period(mentorship)
  end
end

print_seed_info("\n🌱 GIAS Updates:")

print_seed_info("\n🐉 Creating Test Schools:")

ambition = LeadProvider.find_by!(name: "Ambition Institute")
teach_first = LeadProvider.find_by!(name: "Teach First")
ucl = LeadProvider.find_by!(name: "UCL Institute of Education")

monsters_college = FactoryBot.create(:gias_school, :with_school, :closed, closed_on: Date.new(2026, 4, 30), urn: 9_123_500, name: "Monsters College").tap do |school|
  describe_school(school)
end

school_of_excellence = FactoryBot.create(:gias_school, :with_school, status: :open, opened_on: nil, urn: 9_123_501, name: "Michael Wazowski School of Excellence").tap do |school|
  describe_school(school)
end

girls_high_school = FactoryBot.create(:gias_school, :with_school, status: :closed, closed_on: Date.new(2026, 4, 30), urn: 9_123_502, name: "Abigail Hardscrabble High School for Girls").tap do |school|
  describe_school(school)
end

primary_school = FactoryBot.create(:gias_school, :with_school, :closed, closed_on: Date.new(2026, 5, 31), urn: 9_123_503, name: "Monsters Primary School").tap do |school|
  describe_school(school)
end

prep_school = FactoryBot.create(:gias_school, status: :open, opened_on: Date.new(2026, 5, 31), urn: 9_123_504, name: "James P. Sullivan Preparatory School").tap do |school|
  describe_school(school)
end

closed_school = FactoryBot.create(:gias_school, :with_school, :closed, closed_on: Date.new(2026, 4, 30), urn: 9_123_505, name: "Frank McCay Technical College").tap do |school|
  describe_school(school)
end

open_school = FactoryBot.create(:gias_school, status: :open, opened_on: Date.new(2026, 3, 31), urn: 9_123_506, name: "Monsters Junior School").tap do |school|
  describe_school(school)
end

monstropolis_academy = FactoryBot.create(:gias_school, :with_school, status: :open, opened_on: Date.new(2026, 1, 30), urn: 9_123_507, name: "Monstropolis Academy").tap do |school|
  describe_school(school)
end

counter = 0

counter = populate_school(monsters_college, ucl, counter)
counter = populate_school(school_of_excellence, teach_first, counter)
counter = populate_school(girls_high_school, ucl, counter)
counter = populate_school(primary_school, ambition, counter)
counter = populate_school(closed_school, ucl, counter)
counter = populate_school(monstropolis_academy, ambition, counter)

counter = overlap_scenarios(predecessor_school: monsters_college, successor_school: school_of_excellence, lead_provider: ucl, counter:)
overlap_scenarios(predecessor_school: girls_high_school, successor_school: monstropolis_academy, lead_provider: ucl, counter:)

print_seed_info("\n🌱 Closures:")
print_seed_info("🔒 #{Colourize.text(closed_school.name, :yellow)} (URN: #{Colourize.text(closed_school.urn, :yellow)}) closed on #{Colourize.text(closed_school.closed_on, :yellow)}", indent: 2)

print_seed_info("\n🌱 Openings:")
print_seed_info("🔓 #{Colourize.text(open_school.name, :yellow)} (URN: #{Colourize.text(open_school.urn, :yellow)}) opened on #{Colourize.text(open_school.opened_on, :yellow)}", indent: 2)

print_seed_info("\n🌱 Changes:")

FactoryBot.create(:gias_school_link,
                  :successor_unique,
                  from_gias_school: primary_school,
                  to_gias_school: prep_school).tap do |school_link|
  describe_school_link(school_link)
end

print_seed_info("\n🌱 Mergers:")

FactoryBot.create(:gias_school_link,
                  :successor_merged,
                  from_gias_school: monsters_college,
                  to_gias_school: school_of_excellence).tap do |school_link|
  describe_school_link(school_link)
end

FactoryBot.create(:gias_school_link,
                  :successor_amalgamated,
                  from_gias_school: girls_high_school,
                  to_gias_school: monstropolis_academy).tap do |school_link|
  describe_school_link(school_link)
end
