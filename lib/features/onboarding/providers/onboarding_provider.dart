import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../onboarding_storage.dart';

enum OnboardingStatus {
  checking,
  completed,
  notCompleted,
}

class OnboardingState {
  final OnboardingStatus status;

  const OnboardingState({
    this.status = OnboardingStatus.checking,
  });

  bool get isChecking => status == OnboardingStatus.checking;
  bool get isCompleted => status == OnboardingStatus.completed;
  bool get isNotCompleted => status == OnboardingStatus.notCompleted;
}

class OnboardingNotifier extends Notifier<OnboardingState> {
  late final OnboardingStorage _storage;

  @override
  OnboardingState build() {
    _storage = ref.read(onboardingStorageProvider);

    return const OnboardingState();
  }

  Future<void> initialize() async {
    state = const OnboardingState(
      status: OnboardingStatus.checking,
    );

    final completed = await _storage.isCompleted();

    state = OnboardingState(
      status: completed
          ? OnboardingStatus.completed
          : OnboardingStatus.notCompleted,
    );
  }

  Future<void> complete() async {
    await _storage.markAsCompleted();

    state = const OnboardingState(
      status: OnboardingStatus.completed,
    );
  }

  Future<void> reset() async {
    await _storage.reset();

    state = const OnboardingState(
      status: OnboardingStatus.notCompleted,
    );
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
  OnboardingNotifier.new,
);

final onboardingStorageProvider = Provider<OnboardingStorage>((ref) {
  return OnboardingStorage();
});