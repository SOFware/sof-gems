# frozen_string_literal: true

require "date"
require_relative "military_date_range/version"

class MilitaryDateRange
  def initialize(start_value, end_value)
    raise ArgumentError, "start and end are required" if start_value.nil? || end_value.nil?

    start_with_time = time_bearing?(start_value)
    end_with_time = time_bearing?(end_value)
    raise ArgumentError, "mixed date/time range" if start_with_time ^ end_with_time

    @start_date = coerce(start_value)
    @end_date = coerce(end_value)
    @show_time = start_with_time
  end

  def result
    return time_range_result if show_time

    if single_day?
      single_day_format start_date
    elsif same_month? && same_year?
      same_month_format
    elsif same_year?
      same_year_format
    else
      different_year_format
    end
  end

  private

  attr_reader :start_date, :end_date, :show_time

  def time_bearing?(value)
    value.respond_to?(:hour)
  end

  def coerce(value)
    value.is_a?(String) ? Date.parse(value) : value
  end

  def single_day?
    start_date == end_date
  end

  def same_day?
    start_date.to_date == end_date.to_date
  end

  def same_month?
    start_date.month == end_date.month
  end

  def same_year?
    start_date.year == end_date.year
  end

  def single_day_format(date)
    date.strftime("%e %b %Y")
  end

  def short_day_format(date)
    date.strftime("%e %b")
  end

  def same_month_format
    parts = date_parts(start_date)
    parts[0] = [parts[0], end_date.day].join("-")
    parts.join(" ")
  end

  def same_year_format
    [short_day_format(start_date), single_day_format(end_date)].join(" - ")
  end

  def different_year_format
    [single_day_format(start_date), single_day_format(end_date)].join(" - ")
  end

  def time_range_result
    if same_day?
      same_day_time_format
    elsif same_year?
      [endpoint(start_date), endpoint(end_date, year: true)].join(" - ")
    else
      [endpoint(start_date, year: true), endpoint(end_date, year: true)].join(" - ")
    end
  end

  def same_day_time_format
    return "#{single_day_format(start_date)} #{clock(start_date)}" if start_date == end_date

    "#{single_day_format(start_date)}, #{clock(start_date)} - #{clock(end_date)}"
  end

  def endpoint(date, year: false)
    formatted = year ? single_day_format(date) : short_day_format(date)
    "#{formatted} #{clock(date)}"
  end

  def clock(time)
    time.strftime("%H%M")
  end

  def date_parts(date)
    single_day_format(date).split
  end
end
