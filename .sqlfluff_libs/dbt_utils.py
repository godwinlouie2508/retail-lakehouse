"""Lint-time stand-ins for the dbt_utils macros used in models. SQLFluff only."""


def generate_surrogate_key(columns):
    return "md5('key')"


def date_spine(datepart, start_date, end_date):
    return "select current_date() as date_day"
