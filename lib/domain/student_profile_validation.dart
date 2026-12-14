/// Validation to apply when the profile API is connected.
/// A valid student name contains exactly four non-empty name parts.
bool hasFourPartStudentName(String value) =>
    value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .length ==
    4;
