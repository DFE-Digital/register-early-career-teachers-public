# @param school [School]
# @return [void]
def describe_school(school)
  school_urn = Colourize.text(school.urn, :yellow)
  print_seed_info("#{school.name} (#{school_urn})", indent: 2)
end
