namespace :product_review do
  desc "Set up TRN merge induction and ECT period scenarios (#4644)"
  task "4644" => :environment do
    abort("Only available in development and review environments") unless Rails.env.development? || Rails.env.review?

    today = Date.current
    mentor_trn = "8000116"

    scenarios = [
      {
        number: 1,
        title: "Source passed induction; destination has ongoing periods",
        induction_teacher: :source,
        induction_outcome: :pass,
        periods: { source: :finished, destination: :ongoing },
        expected: "There should be two at_school_periods. The previouslyongoing, at_school, training and mentorship periods should finish today."
      },
      {
        number: 2,
        title: "Source passed induction; destination has future periods",
        induction_teacher: :source,
        induction_outcome: :pass,
        periods: { source: :finished, destination: :future },
        expected: "There should be one at_school_period. The unstarted ECT, training and mentorship periods should have been removed."
      },
      {
        number: 3,
        title: "Destination passed induction; source has ongoing periods",
        induction_teacher: :destination,
        induction_outcome: :pass,
        periods: { source: :ongoing, destination: :finished },
        expected: "There should be two at_school_periods. The previously ongoing at_school, training and mentorship periods should finish today."
      },
      {
        number: 4,
        title: "Destination passed induction; source has future periods",
        induction_teacher: :destination,
        induction_outcome: :pass,
        periods: { source: :future, destination: :finished },
        expected: "There should be one at_school_period, which finished in the past. The unstarted ECT, training and mentorship periods should have been removed."
      },
      {
        number: 5,
        title: "Source passed induction; ongoing destination period overlaps finished source period",
        induction_teacher: :source,
        induction_outcome: :pass,
        periods: { source: :finished, destination: :overlapping },
        expected: "There should be one at_school_period. The at_school, training and mentorship periods should finish today."
      },
      {
        number: 6,
        title: "Destination passed induction; ongoing source period overlaps finished destination period",
        induction_teacher: :destination,
        induction_outcome: :pass,
        periods: { source: :overlapping, destination: :finished },
        expected: "There should be one at_school_period. The at_school, training and mentorship periods should finish today."
      },
      {
        number: 7,
        title: "Source failed induction; destination has ongoing periods",
        induction_teacher: :source,
        induction_outcome: :fail,
        periods: { source: :finished, destination: :ongoing },
        expected: "There should be two at_school_periods. The previously ongoing at_school, training and mentorship periods should finish today."
      },
      {
        number: 8,
        title: "Destination failed induction; source has future periods",
        induction_teacher: :destination,
        induction_outcome: :fail,
        periods: { source: :future, destination: :finished },
        expected: "There should be one at_school_period. The unstarted ECT, training and mentorship periods should have been removed."
      }
    ]

    scenario_trns = scenarios.to_h do |scenario|
      source_trn = 8_000_100 + ((scenario[:number] - 1) * 2)
      [scenario[:number], [source_trn.to_s, (source_trn + 1).to_s]]
    end
    trns = scenario_trns.values.flatten + [mentor_trn]

    existing_trns = Teacher.where(trn: trns).pluck(:trn)
    if existing_trns.any?
      abort("TRN(s) already exist: #{existing_trns.join(', ')}. Remove or change the demo TRNs before running this task again.")
    end

    ApplicationRecord.transaction do
      school = School.find_by!(urn: 2_976_163) # brookfield

      mentor_teacher = FactoryBot.create(
        :teacher,
        trn: mentor_trn,
        trs_first_name: "Review 4644 Mentor",
        trs_last_name: "Example"
      )

      mentor = FactoryBot.create(
        :mentor_at_school_period,
        teacher: mentor_teacher,
        school:,
        started_on: today - 3.years,
        finished_on: nil
      )

      scenarios.each do |scenario|
        number = scenario[:number]
        source_trn, destination_trn = scenario_trns.fetch(number)

        Rails.logger.info("Creating destination teacher for scenario #{number}")

        induction_trait = :induction_in_progress

        if scenario[:induction_teacher] == :destination
          induction_trait = scenario[:induction_outcome] == :fail ? :induction_failed : :induction_passed
        end

        destination = FactoryBot.create(
          :teacher,
          induction_trait,
          trn: destination_trn,
          trs_first_name: "Destination #{number}",
          trs_last_name: "Induction"
        )

        Rails.logger.info("Creating source teacher for scenario #{number}")

        induction_trait = :induction_in_progress

        if scenario[:induction_teacher] == :source
          induction_trait = scenario[:induction_outcome] == :fail ? :induction_failed : :induction_passed
        end

        source = FactoryBot.create(
          :teacher,
          :merged_in_trs,
          induction_trait,
          trn: source_trn,
          trs_first_name: "Source #{number}",
          trs_last_name: "Induction",
          trs_redirected_to: destination.trn,
          trs_response: "permanent_redirect"
        )

        induction_teacher = scenario[:induction_teacher] == :source ? source : destination

        scenario[:periods].each do |owner, period_state|
          teacher = owner == :source ? source : destination
          started_on = case period_state
                       when :ongoing
                         11.months.ago
                       when :overlapping
                         18.months.ago
                       when :future
                         1.month.from_now
                       when :finished
                         2.years.ago
                       end
          finished_on = period_state == :finished ? 13.months.ago : nil

          mentee = FactoryBot.create(
            :ect_at_school_period,
            teacher:,
            school:,
            started_on:,
            finished_on:
          )

          FactoryBot.create(
            :training_period,
            :for_ect,
            :school_led,
            ect_at_school_period: mentee,
            started_on:,
            finished_on:
          )

          FactoryBot.create(
            :mentorship_period,
            mentee:,
            mentor:,
            started_on:,
            finished_on:
          )

          next unless owner == scenario[:induction_teacher]

          FactoryBot.create(
            :induction_period,
            scenario[:induction_outcome],
            teacher: induction_teacher,
            started_on:,
            finished_on:
          )
        end
      end
    end

    puts "Product review #4644 scenarios created."

    scenarios.each do |scenario|
      number = scenario[:number]
      source_trn, destination_trn = scenario_trns.fetch(number)

      puts <<~SUMMARY

        #{number}. #{scenario[:title]}
           Source TRN:      #{source_trn}
           Destination TRN: #{destination_trn}
           Expected:        #{scenario[:expected]}
      SUMMARY
    end
  end
end
