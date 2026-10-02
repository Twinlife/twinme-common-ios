Coding rules for the TwinmeCommonFramework:

## 1. General Principles

- Read the top-level `CODING_GUIDELINES.md` and follow the `General Principles`.

## 2. Services

Services in `TwinmeCommon/Services` directory should follow the following rules:

- follow the section `4. State machines` in the top-level `CODING_GUIDELINES.md`
- the service classes should inherit from `AbstractTwinmeService`,
- the service delegate methods must be executed from the main UI thread, the
  following code pattern can be used:
  ```Objective-C
      dispatch_async(dispatch_get_main_queue(), ^{
        if (self.delegate) {
            [self.delegate hideProgressIndicator];
        }
    });
  ```
- a service that uses a twinlife service or a twinme service through the `TLTwinmeContext`
  interface should define the delegate or callback block with a name prefixed by `on`
  and the method must be internal to the service (ie, not exposed in the `.h`). Example:
  ```Objective-C
  ...
     [[self.twinmeContext getTwincodeOutboundService] getTwincodeWithTwincodeId:self.invitationDescriptor.groupTwincodeId
                refreshPeriod:TL_REFRESH_PERIOD withBlock:^(TLBaseServiceErrorCode errorCode, TLTwincodeOutbound *twincodeOutbound) {
        [self onGetTwincodeOutbound:twincodeOutbound errorCode:errorCode];
     }];
  ...
  - (void)onGetTwincodeOutbound:(nonnull TLTwincodeOutbound *)twincodeOutbound errorCode:(TLBaseServiceErrorCode)errorCode {
    ...
  }
  ```
- the service public methods are executed from the main UI thread, but the service `onOperation()`
  must be executed from the twinlife executor's thread,
- a service public method executed from the main UI thread, should call `startOperation()` to
  trigger the execution of `onOperation()`.
- the `AdminService` is an exception and does not need to inherit from the `AbstractTwinmeService`.
- the `dispose()` operation of the service must call the super method when it is defined.

