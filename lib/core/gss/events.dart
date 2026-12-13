// © 2026 G-SS CO.,LTD
/// GIC event catalogue (events.yaml, master in coltdgss/gss-core): names and parameter types.
/// test/app/gss_events_catalogue_test.dart keeps this in step with events.yaml.
/// Types: 'str' (a short code, never user text), 'int', 'bool'.
const Map<String, Map<String, String>> gssEventCatalogue = {
  // gss_core
  'gss_app_ready': {'startup_ms': 'int', 'cold': 'bool'},
  'gss_consent_result': {
    'ump_status': 'str',
    'personalized': 'bool',
    'region_group': 'str',
  },
  'gss_age_band': {'band': 'str'},
  'gss_ad_request': {'format': 'str', 'placement': 'str'},
  'gss_ad_show_failed': {'format': 'str', 'placement': 'str', 'reason': 'str'},
  'gss_ad_reward': {'placement': 'str'},
  'gss_rating_prompt': {'result': 'str'},
  // app (typed helpers)
  'gss_onboarding_step': {'step': 'str', 'index': 'int'},
  'gss_onboarding_done': {},
  'gss_core_action': {'action': 'str'},
  'gss_feature_use': {'fn_id': 'str'},
  'gss_paywall_view': {'placement': 'str'},
};

/// GIC user properties (events.yaml user_properties) plus app extensions
/// listed in gss-app.yaml app_user_properties. Values are short codes only.
const Set<String> gssUserProperties = {
  'gss_app_code',
  'gss_archetype',
  'gss_age_band',
  'gss_consent_state',
  'gss_channel',
  // gss-app.yaml app_user_properties (T-026; proposed to G-001 for GIC).
  'gss_ad_cohort',
};
