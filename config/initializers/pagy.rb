Pagy::OPTIONS[:limit] = 20 # items per page
Pagy::OPTIONS[:api_per_page] = 100 # items per page (API)
Pagy::OPTIONS[:api_max_per_page] = 3_000 # max items per page (API)
Pagy::OPTIONS.freeze
