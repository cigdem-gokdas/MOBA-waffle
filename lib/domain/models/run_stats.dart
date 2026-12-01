class RunStats {
  int generated = 0;
  int correct = 0;
  int incorrect = 0;
  int lost = 0;
  int unfinished = 0;
  int coinsEarned = 0; // reward values arrive in M4

  /// Remaining patience (seconds) at each correct serve.
  final List<double> patienceAtServe = [];

  double get averagePatienceAtServe => patienceAtServe.isEmpty
      ? 0
      : patienceAtServe.reduce((a, b) => a + b) / patienceAtServe.length;
}
