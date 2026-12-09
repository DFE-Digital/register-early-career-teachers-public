def describe_contract_period(cp)
  print_seed_info("#{cp.year} (running from #{cp.started_on} until #{cp.finished_on})", indent: 2)
end

# Seed contract periods and attributes same as in production
# Freezing contract periods happens in the final seed file.
[
  { year: 2021,
    enabled: false,
    mentor_funding_enabled: false,
    detailed_evidence_types_enabled: false,
    uplift_fees_enabled: true,
    declarations_in_sequence_enabled: false },
  { year: 2022,
    enabled: false,
    mentor_funding_enabled: false,
    detailed_evidence_types_enabled: false,
    uplift_fees_enabled: true,
    declarations_in_sequence_enabled: false },
  { year: 2023,
    enabled: true,
    mentor_funding_enabled: false,
    detailed_evidence_types_enabled: false,
    uplift_fees_enabled: true,
    declarations_in_sequence_enabled: false },
  { year: 2024,
    enabled: true,
    mentor_funding_enabled: false,
    detailed_evidence_types_enabled: false,
    uplift_fees_enabled: true,
    declarations_in_sequence_enabled: false },
  { year: 2025,
    enabled: true,
    mentor_funding_enabled: true,
    detailed_evidence_types_enabled: true,
    uplift_fees_enabled: false,
    declarations_in_sequence_enabled: true },
  { year: 2026,
    enabled: true,
    mentor_funding_enabled: true,
    detailed_evidence_types_enabled: true,
    uplift_fees_enabled: false,
    declarations_in_sequence_enabled: true }
].each do |data|
  FactoryBot.create(:contract_period,
                    year: data[:year],
                    enabled: data[:enabled],
                    mentor_funding_enabled: data[:mentor_funding_enabled],
                    detailed_evidence_types_enabled: data[:detailed_evidence_types_enabled],
                    uplift_fees_enabled: data[:uplift_fees_enabled],
                    declarations_in_sequence_enabled: data[:declarations_in_sequence_enabled],
                    # 2021 and 2022 are frozen once their associations are created
                    payments_frozen_at: nil).tap { |cp| describe_contract_period(cp) }
end
