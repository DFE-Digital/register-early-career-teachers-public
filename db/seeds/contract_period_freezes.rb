{
  2021 => Time.zone.local(2024, 6, 18),
  2022 => Time.zone.local(2025, 6, 16),
}.each do |year, frozen_at|
  contract_period = ContractPeriod.find_by!(year:)
  contract_period.update!(payments_frozen_at: frozen_at)

  print_seed_info(
    "☃️ Payments frozen for #{Colourize.text(year, :yellow)} on #{Colourize.text(frozen_at.to_date, :blue)}",
    indent: 2
  )
end
