enum AvgMode {
  raw,
  avg10,
  avg20,
  avg30,
}

String avgModeLabel(AvgMode mode) {
  switch (mode) {
    case AvgMode.raw:
      return 'Live';
    case AvgMode.avg10:
      return 'Avg 10';
    case AvgMode.avg20:
      return 'Avg 20';
    case AvgMode.avg30:
      return 'Avg 30';
  }
}
