# frozen_string_literal: true

class ListedController < Requests::FlaggedController
  requires_feature :reports
end
