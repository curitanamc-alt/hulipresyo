-- HuliPresyo clean start
-- Deletes all data rows so the app starts with empty tables.
-- Keeps auth users and profiles so existing logins still work.
-- Run this once in Supabase Dashboard > SQL Editor.

truncate table
  public.fish_prices,
  public.fish_species,
  public.catch_logs,
  public.reports,
  public.notifications,
  public.fish_submissions,
  public.price_alerts
restart identity cascade;
