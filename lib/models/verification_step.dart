/// What a creator finishes before submitting their profile for review.
enum VerificationStep { instagram, profile, service, bank }

enum StepStatus { todo, submitting, done, failed }

class VerificationStepState {
  const VerificationStepState(this.status, {this.detail, this.error});

  const VerificationStepState.todo() : this(StepStatus.todo);

  final StepStatus status;

  /// Masked summary shown once the step is done, e.g. `Account ending 4321`.
  final String? detail;
  final String? error;
}
