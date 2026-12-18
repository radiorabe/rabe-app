/// Queer Mode — Domain constants.
///
/// Defines which show names trigger the rainbow easter egg.
/// Matching is case-insensitive and uses substring containment,
/// so "QueerUp Radio" matches "queerup radio", "QueerUp Radio Spezial", etc.
library;

/// Show names (or fragments) that activate queer mode.
///
/// Add entries here to expand the list of triggering shows.
/// Matching is case-insensitive and checks whether the current
/// show name *contains* any of these strings.
const List<String> queerModeShowTriggers = ['queerup'];
