/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import "AbstractTwinmeService.h"

@class TLAuthenticator;
@class TLAuthenticatorRequest;

//
// Protocol: AuthenticateServiceDelegate
//

@protocol AuthenticateServiceDelegate <AbstractTwinmeDelegate>

/// The authenticator was created and the service was notified.
- (void)onCreateAuthenticator:(nonnull TLAuthenticator *)authenticator;

/// The authenticator was not created: BAD_SIGNATURE when the challenge code is wrong, ITEM_NOT_FOUND when
/// the bind request is unknown or has expired.
- (void)onCreateAuthenticatorError:(TLBaseServiceErrorCode)errorCode;

/// The authenticator was deleted.
- (void)onDeleteAuthenticatorWithAuthenticatorId:(nonnull NSUUID *)authenticatorId;

@optional

/// The authenticators were retrieved.
- (void)onGetAuthenticators:(nonnull NSArray<TLAuthenticator *> *)authenticators;

@end

//
// Interface: AuthenticateService
//

/**
 * Service used by the authenticate view controller to accept or decline an authenticator bind or auth
 * request received from a service with the `auth::invite` or `auth::request` invocation.
 *
 * When the user accepts, the challenge code entered by the user is passed to the twinme context
 * which verifies the service challenge signature, creates the authenticator and sends the
 * `auth::bind` invocation to the service.
 *
 * The authenticate workflow is similar but relies on the `TLAuthenticator` object that was
 * established and triggers the sending of `auth::response` invocation to the service.
 */
@interface AuthenticateService : AbstractTwinmeService

- (nullable instancetype)initWithTwinmeContext:(nonnull TLTwinmeContext *)twinmeContext delegate:(nonnull id<AuthenticateServiceDelegate>)delegate authRequestId:(nullable NSString *)authRequestId;

/// Get the pending bind or authenticate request.
/// @param requestId the request id (the subject id and the repository content id).
/// @return the pending request, or nil if there is none or it has expired.
- (nullable TLAuthenticatorRequest *)getAuthenticateRequestWithRequestId:(nonnull NSString *)requestId;

/// Accept the bind request with the challenge code entered by the user.
- (void)acceptBindRequestWithChallengeCode:(nonnull NSString *)challengeCode;

/// Decline the bind request.
- (void)declineBindRequest;

/// Get the list of authenticators.
- (void)getAuthenticators;

/// Delete an authenticator selected by the user.
- (void)deleteAuthenticator:(nonnull TLAuthenticator *)authenticator;

/// Accept the authenticate request with the challenge code entered by the user.
- (void)acceptAuthenticateRequestWithChallengeCode:(nonnull NSString *)challengeCode;

@end
