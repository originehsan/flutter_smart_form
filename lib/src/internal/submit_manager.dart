// import 'package:flutter_smart_form/src/core/smart_form_controller.dart';
// import 'package:flutter_smart_form/src/core/submit_result.dart';

// /// Owns the submit state machine.
// ///
// /// Guards against double submit and manages the active [SubmitHandle].
// /// SmartFormController delegates all phase tracking here.
// final class SubmitManager {
//   SubmitPhase _phase = SubmitPhase.idle;
//   SubmitHandle? _activeHandle;

//   SubmitPhase get phase => _phase;
//   bool get isSubmitting => _phase == SubmitPhase.submitting;
//   bool get isValidating => _phase == SubmitPhase.validating;

//   /// Returns false if a submit is already in progress.
//   bool canSubmit() => _phase == SubmitPhase.idle;

//   void setPhase(SubmitPhase phase) => _phase = phase;

//   void attachHandle(SubmitHandle handle) {
//     _activeHandle = handle;
//   }

//   /// Cancels the active handle and clears it.
//   void cancelHandle() {
//     _activeHandle?.cancel();
//     _activeHandle = null;
//   }

//   /// Resets phase to idle and cancels active handle.
//   void reset() {
//     _phase = SubmitPhase.idle;
//     cancelHandle();
//   }
// }