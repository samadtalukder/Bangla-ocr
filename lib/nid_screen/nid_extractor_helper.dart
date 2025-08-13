class NidData {
  String? nameBangla;
  String? nameEnglish;
  String? father;
  String? mother;
  String? nid;
  String? dob;

  NidData({
    this.nameBangla,
    this.nameEnglish,
    this.father,
    this.mother,
    this.nid,
    this.dob,
  });

  @override
  String toString() {
    return '''
NID Data:
Name (Bangla): $nameBangla
Name (English): $nameEnglish
Father: $father
Mother: $mother
NID: $nid
Date of Birth: $dob
''';
  }
}

class NewFormatNidParser {
  static NidData? parse(String ocrText) {
    try {
      final lines = ocrText.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList();

      String? nameBangla;
      String? nameEnglish;
      String? father;
      String? mother;
      String? nid;
      String? dob;

      for (int i = 0; i < lines.length; i++) {
        String line = lines[i];

        if (line.contains('নাম') && !line.contains('Name')) {
          nameBangla = _extractAfterPatternNewFormat(line, ['নাম', 'মাম', 'নাাম']);
        }

        if (line.startsWith('Name') && !line.contains('নাম')) {
          nameEnglish = _extractAfterColonNewFormat(line);
        }

        if (line.contains('পিতা') || line.contains('মিতা') || line.contains('পিবা')) {
          father = _extractAfterPatternNewFormat(line, ['পিতা', 'মিতা', 'পিবা']);
        }

        if (line.contains('মাতা') || line.contains('মাবা')) {
          mother = _extractAfterPatternNewFormat(line, ['মাতা', 'মাবা']);
        }

        if (line.contains('Date of Birth') || line.toLowerCase().contains('birth')) {
          dob = _extractDateOfBirthNewFormat(line);
        }

        if (line.contains('NID No') || line.toLowerCase().contains('nid')) {
          nid = _extractAndProcessNid(line);
          // If NID not found on same line, check next line
          if (nid == null && i + 1 < lines.length) {
            nid = _extractAndProcessNid(lines[i + 1]);
          }
        }
      }

      return NidData(
        nameBangla: nameBangla,
        nameEnglish: nameEnglish,
        father: father,
        mother: mother,
        nid: nid,
        dob: dob,
      );
    } catch (e) {
      print('Error parsing new format NID: $e');
      return null;
    }
  }
}

class OldFormatNidParser {
  static NidData? parse(String ocrText) {
    try {
      final lines = ocrText.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList();

      String? nameBangla;
      String? nameEnglish;
      String? father;
      String? mother;
      String? nid;
      String? dob;

      for (int i = 0; i < lines.length; i++) {
        String line = lines[i];

        if ((line.contains('নাম:') || line.contains('নাম ;')) && !line.contains('Name:')) {
          nameBangla = _extractAfterColonOrSemicolon(line);
        }

        if (line.contains('Name:') && !line.contains('নাম')) {
          nameEnglish = _extractAfterColon(line);
        }

        if (line.contains('পিতা;') || line.contains('পিতা:') || line.contains('পিতা ')) {
          father = _extractAfterPattern(line, ['পিতা;', 'পিতা:', 'পিতা']);
        }

        if (line.contains('মাতা:') || line.contains('মাতা ')) {
          mother = _extractAfterPattern(line, ['মাতা:', 'মাতা']);
        }

        if (line.contains('Date of Birth:') || line.toLowerCase().contains('birth:')) {
          dob = _extractDateOfBirth(line);
        }

        if (line.contains('ID NO:') || line.toLowerCase().contains('id no') ||
            line.toLowerCase().contains('id:') || _containsLongNidPattern(line)) {
          nid = _extractAndProcessNid(line);
          // If NID not found on same line, check next line
          if (nid == null && i + 1 < lines.length) {
            nid = _extractAndProcessNid(lines[i + 1]);
          }
        }
      }

      return NidData(
        nameBangla: nameBangla,
        nameEnglish: nameEnglish,
        father: father,
        mother: mother,
        nid: nid,
        dob: dob,
      );
    } catch (e) {
      print('Error parsing old format NID: $e');
      return null;
    }
  }
}

class NidParser {
  static NidData? parse(String ocrText) {
    if (ocrText.isEmpty) return null;

    if (_isNewFormat(ocrText)) {
      return NewFormatNidParser.parse(ocrText);
    } else if (_isOldFormat(ocrText)) {
      return OldFormatNidParser.parse(ocrText);
    }

    var result = NewFormatNidParser.parse(ocrText);
    if (result != null && result.nid != null) {
      return result;
    }

    return OldFormatNidParser.parse(ocrText);
  }

  static bool _isNewFormat(String text) {
    RegExp newFormatPattern = RegExp(r'\b\d{3}\s+\d{3}\s+\d{4}\b');
    return newFormatPattern.hasMatch(text) || text.contains('NID No');
  }

  static bool _isOldFormat(String text) {
    RegExp oldFormatPattern = RegExp(r'\b\d{13,17}\b');
    RegExp spaceSeparatedPattern = RegExp(r'\b\d{8,10}\s+\d{5,8}\b');
    return oldFormatPattern.hasMatch(text) ||
        spaceSeparatedPattern.hasMatch(text) ||
        text.contains('ID NO:') ||
        text.toLowerCase().contains('id no');
  }
}

// New method to extract and process NID
String? _extractAndProcessNid(String line) {
  print('DEBUG: Starting NID extraction from: $line'); // Debug print

  // First extract the raw NID with spaces
  String? rawNid = _extractRawNid(line);
  if (rawNid == null) {
    print('DEBUG: No raw NID found'); // Debug print
    return null;
  }

  print('DEBUG: Raw NID found: $rawNid'); // Debug print

  // Remove all whitespace and get clean digits
  String cleanNid = rawNid.replaceAll(RegExp(r'\s+'), '');
  print('DEBUG: Clean NID: $cleanNid (length: ${cleanNid.length})'); // Debug print

  // Check if it's 10 digit or non-10 digit and process accordingly
  if (cleanNid.length == 10) {
    String? result = _processTenDigitNid(cleanNid);
    print('DEBUG: 10-digit NID result: $result'); // Debug print
    return result;
  } else {
    String? result = _processNonTenDigitNid(cleanNid);
    print('DEBUG: Non-10-digit NID result: $result'); // Debug print
    return result;
  }
}

// Extract raw NID with potential spaces
String? _extractRawNid(String line) {
  print('DEBUG: Processing line: $line'); // Debug print

  // First try: Look for 3+3+4 pattern (most common for new format)
  RegExp pattern334 = RegExp(r'\b(\d{3})\s+(\d{3})\s+(\d{4})\b');
  Match? match = pattern334.firstMatch(line);
  if (match != null) {
    String result = '${match.group(1)} ${match.group(2)} ${match.group(3)}';
    print('DEBUG: Found 3+3+4 pattern: $result'); // Debug print
    return result;
  }

  // Second try: Look for 4+3+3+3 pattern (13-digit format)
  RegExp pattern4333 = RegExp(r'\b(\d{4})\s+(\d{3})\s+(\d{3})\s+(\d{3})\b');
  match = pattern4333.firstMatch(line);
  if (match != null) {
    String result = '${match.group(1)} ${match.group(2)} ${match.group(3)} ${match.group(4)}';
    print('DEBUG: Found 4+3+3+3 pattern: $result'); // Debug print
    return result;
  }

  // Third try: Any sequence of digits with spaces that totals 10-17 digits
  RegExp flexiblePattern = RegExp(r'\b(\d+(?:\s+\d+)+)\b');
  Iterable<Match> allMatches = flexiblePattern.allMatches(line);
  for (Match flexMatch in allMatches) {
    String candidate = flexMatch.group(1)!;
    String cleanCandidate = candidate.replaceAll(RegExp(r'\s+'), '');
    if (cleanCandidate.length >= 10 && cleanCandidate.length <= 17) {
      print('DEBUG: Found flexible pattern: $candidate (clean: $cleanCandidate)'); // Debug print
      return candidate;
    }
  }

  // Fourth try: Continuous digits
  RegExp continuousPattern = RegExp(r'\b(\d{10,17})\b');
  match = continuousPattern.firstMatch(line);
  if (match != null) {
    print('DEBUG: Found continuous pattern: ${match.group(1)}'); // Debug print
    return match.group(1);
  }

  // Last resort: Any digits sequence
  List<RegExpMatch> allNumbers = RegExp(r'\d+').allMatches(line).toList();
  for (var numMatch in allNumbers) {
    String number = numMatch.group(0)!;
    if (number.length >= 10 && number.length <= 17) {
      print('DEBUG: Found fallback pattern: $number'); // Debug print
      return number;
    }
  }

  print('DEBUG: No NID pattern found in line'); // Debug print
  return null;
}

// Process 10-digit NID
String? _processTenDigitNid(String cleanNid) {
  if (cleanNid.length == 10) {
    // 10-digit NID is valid as is
    return cleanNid;
  }
  return null;
}

// Process non-10-digit NID (13-17 digits)
String? _processNonTenDigitNid(String cleanNid) {
  if (cleanNid.length >= 13 && cleanNid.length <= 17) {
    // Non-10-digit NID is valid as is
    return cleanNid;
  }
  return null;
}

String? _extractAfterColonNewFormat(String line) {
  int colonIndex = line.indexOf(':');
  if (colonIndex != -1 && colonIndex < line.length - 1) {
    return line.substring(colonIndex + 1).trim();
  }
  return null;
}

String? _extractAfterPatternNewFormat(String line, List<String> patterns) {
  for (String pattern in patterns) {
    int patternIndex = line.indexOf(pattern);
    if (patternIndex != -1) {
      String remaining = line.substring(patternIndex + pattern.length).trim();
      remaining = remaining.replaceFirst(RegExp(r'^[:;]\s*'), '');
      if (remaining.isNotEmpty) {
        return remaining;
      }
    }
  }
  return null;
}

String? _extractDateOfBirthNewFormat(String line) {
  RegExp datePattern = RegExp(r'\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+(\d{4})\b', caseSensitive: false);
  RegExp numericDatePattern = RegExp(r'\b(\d{1,2})[/\-](\d{1,2})[/\-](\d{4})\b');

  Match? match = datePattern.firstMatch(line);
  if (match != null) {
    return match.group(0);
  }

  match = numericDatePattern.firstMatch(line);
  if (match != null) {
    return match.group(0);
  }

  return null;
}

String? _extractAfterColon(String line) {
  int colonIndex = line.indexOf(':');
  if (colonIndex != -1 && colonIndex < line.length - 1) {
    return line.substring(colonIndex + 1).trim();
  }
  return null;
}

String? _extractAfterPattern(String line, List<String> patterns) {
  for (String pattern in patterns) {
    int patternIndex = line.indexOf(pattern);
    if (patternIndex != -1) {
      String remaining = line.substring(patternIndex + pattern.length).trim();
      remaining = remaining.replaceFirst(RegExp(r'^[:;]\s*'), '');
      if (remaining.isNotEmpty) {
        return remaining;
      }
    }
  }
  return null;
}

String? _extractDateOfBirth(String line) {
  RegExp datePattern = RegExp(r'\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+(\d{4})\b', caseSensitive: false);
  RegExp numericDatePattern = RegExp(r'\b(\d{1,2})[/\-](\d{1,2})[/\-](\d{4})\b');

  Match? match = datePattern.firstMatch(line);
  if (match != null) {
    return match.group(0);
  }

  match = numericDatePattern.firstMatch(line);
  if (match != null) {
    return match.group(0);
  }

  return null;
}

String? _extractAfterColonOrSemicolon(String line) {
  int colonIndex = line.indexOf(':');
  int semicolonIndex = line.indexOf(';');

  int separatorIndex = -1;
  if (colonIndex != -1 && semicolonIndex != -1) {
    separatorIndex = colonIndex < semicolonIndex ? colonIndex : semicolonIndex;
  } else if (colonIndex != -1) {
    separatorIndex = colonIndex;
  } else if (semicolonIndex != -1) {
    separatorIndex = semicolonIndex;
  }

  if (separatorIndex != -1 && separatorIndex < line.length - 1) {
    return line.substring(separatorIndex + 1).trim();
  }
  return null;
}

bool _containsLongNidPattern(String line) {
  RegExp pattern = RegExp(r'\b\d{8,}\s+\d{5,}\b');
  return pattern.hasMatch(line) || RegExp(r'\b\d{13,17}\b').hasMatch(line);
}