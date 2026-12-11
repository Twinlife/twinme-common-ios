/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLFilter.h>

#import <Twinme/TLTwinmeContext.h>
#import <Twinme/TLAuthenticator.h>
#import <Twinme/TLAuthenticatorProtocol.h>

#import "AuthenticateService.h"
#import "AbstractTwinmeService+Protected.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static const int CREATE_AUTHENTICATOR = 1 << 3;
static const int CREATE_AUTHENTICATOR_DONE = 1 << 4;
static const int AUTHENTICATE = 1 << 5;
static const int AUTHENTICATE_DONE = 1 << 6;
static const int DELETE_AUTHENTICATOR = 1 << 7;
static const int DELETE_AUTHENTICATOR_DONE = 1 << 8;
static const int GET_AUTHENTICATORS = 1 << 9;
static const int GET_AUTHENTICATORS_DONE = 1 << 10;

#undef LOG_TAG
#define LOG_TAG @"AuthenticateService"

//
// Interface: AuthenticateService ()
//

@interface AuthenticateService ()

@property (nonatomic, readonly, nullable) NSString *authRequestId;
@property (nonatomic, nullable) NSString *challengeCode;
@property (nonatomic, nullable) TLAuthenticator *authenticatorToDelete;
@property (nonatomic) int work;

- (void)onOperation;

- (void)onCreateAuthenticator:(nullable TLAuthenticator *)authenticator errorCode:(TLBaseServiceErrorCode)errorCode;

- (void)onDeleteAuthenticatorWithAuthenticatorId:(nonnull NSUUID *)authenticatorId;

- (void)onGetAuthenticators:(nonnull NSArray<TLAuthenticator *> *)authenticators;

@end

@interface AuthenticateServiceTwinmeContextDelegate : AbstractTwinmeContextDelegate
@end

@implementation AuthenticateServiceTwinmeContextDelegate

- (void)onDeleteAuthenticatorWithRequestId:(int64_t)requestId authenticatorId:(nonnull NSUUID *)authenticatorId {
    DDLogVerbose(@"%@ onDeleteAuthenticatorWithRequestId: %lld authenticatorId: %@",
                 LOG_TAG, requestId, authenticatorId);

    if ([self.service getOperation:requestId] != DELETE_AUTHENTICATOR) {
        return;
    }
    
    [(AuthenticateService *)self.service onDeleteAuthenticatorWithAuthenticatorId:authenticatorId];
}

@end

//
// Implementation: AuthenticateService
//

@implementation AuthenticateService

- (nullable instancetype)initWithTwinmeContext:(nonnull TLTwinmeContext *)twinmeContext delegate:(nonnull id<AuthenticateServiceDelegate>)delegate authRequestId:(nullable NSString *)authRequestId {
    DDLogVerbose(@"%@ initWithTwinmeContext: %@ delegate: %@ authRequestId: %@", LOG_TAG, twinmeContext, delegate, authRequestId);

    self = [super initWithTwinmeContext:twinmeContext tag:LOG_TAG delegate:delegate];

    if (self) {
        _authRequestId = authRequestId;
        _work = 0;

        self.twinmeContextDelegate = [[AuthenticateServiceTwinmeContextDelegate alloc] initWithService:self];
        [self.twinmeContext addDelegate:self.twinmeContextDelegate];
    }
    return self;
}

- (void)dispose {
    DDLogVerbose(@"%@ dispose", LOG_TAG);

    self.challengeCode = nil;
    self.authenticatorToDelete = nil;

    [super dispose];
}

- (nullable TLAuthenticatorRequest *)getAuthenticateRequestWithRequestId:(nonnull NSString *)requestId {
    DDLogVerbose(@"%@ getAuthenticateRequestWithRequestId: %@", LOG_TAG, requestId);

    return [self.twinmeContext getAuthenticateRequestWithRequestId:requestId];
}

- (void)acceptBindRequestWithChallengeCode:(nonnull NSString *)challengeCode {
    DDLogVerbose(@"%@ acceptBindRequestWithChallengeCode: %@", LOG_TAG, challengeCode);

    self.challengeCode = challengeCode;
    self.state &= ~(CREATE_AUTHENTICATOR | CREATE_AUTHENTICATOR_DONE);
    self.work |= CREATE_AUTHENTICATOR;

    [self startOperation];
}

- (void)declineBindRequest {
    DDLogVerbose(@"%@ declineBindRequest: %@", LOG_TAG, self.authRequestId);

    NSString *authRequestId = self.authRequestId;
    if (authRequestId) {
        [self.twinmeContext declineAuthenticatorWithRequestId:authRequestId];
    }
}

- (void)getAuthenticators {
    DDLogVerbose(@"%@ getAuthenticators", LOG_TAG);

    if ((self.work & GET_AUTHENTICATORS) != 0) {
        return;
    }

    self.state &= ~(GET_AUTHENTICATORS | GET_AUTHENTICATORS_DONE);
    self.work |= GET_AUTHENTICATORS;

    [self startOperation];
}

- (void)deleteAuthenticator:(nonnull TLAuthenticator *)authenticator {
    DDLogVerbose(@"%@ deleteAuthenticator: %@", LOG_TAG, authenticator);

    self.authenticatorToDelete = authenticator;
    self.state &= ~(DELETE_AUTHENTICATOR | DELETE_AUTHENTICATOR_DONE);
    self.work |= DELETE_AUTHENTICATOR;

    [self startOperation];
}

- (void)acceptAuthenticateRequestWithChallengeCode:(nonnull NSString *)challengeCode {
    DDLogVerbose(@"%@ acceptAuthenticateRequestWithChallengeCode: %@", LOG_TAG, challengeCode);

    self.challengeCode = challengeCode;
    self.state &= ~(AUTHENTICATE | AUTHENTICATE_DONE);
    self.work |= AUTHENTICATE;

    [self startOperation];
}

#pragma mark - Private methods

- (void)onOperation {
    DDLogVerbose(@"%@ onOperation", LOG_TAG);

    if (!self.isTwinlifeReady) {
        return;
    }

    NSString *authRequestId = self.authRequestId;
    NSString *challengeCode = self.challengeCode;
    TLAuthenticator *authenticator = self.authenticatorToDelete;
    
    //
    // Work step: create the authenticator for the bind request.
    //
    if ((self.work & CREATE_AUTHENTICATOR) != 0 && authRequestId && challengeCode) {
        if ((self.state & CREATE_AUTHENTICATOR) == 0) {
            self.state |= CREATE_AUTHENTICATOR;

            [self.twinmeContext createAuthenticatorWithRequestId:authRequestId challengeCode:challengeCode withBlock:^(TLBaseServiceErrorCode errorCode, TLAuthenticator * _Nullable authenticator) {
                [self onCreateAuthenticator:authenticator errorCode:errorCode];
            }];
            return;
        }
        if ((self.state & CREATE_AUTHENTICATOR_DONE) == 0) {
            return;
        }
    }

    //
    // Work step: answer the authenticate request.
    //
    if ((self.work & AUTHENTICATE) != 0 && authRequestId && challengeCode) {
        if ((self.state & AUTHENTICATE) == 0) {
            self.state |= AUTHENTICATE;

            // The authenticate operation (`auth::response` invocation) is not yet available in the twinme context.
            [self.twinmeContext authenticateWithRequestId:authRequestId challengeCode:challengeCode withBlock:^(TLBaseServiceErrorCode errorCode, TLAuthenticator * _Nullable authenticator) {
                [self onAuthenticate:authenticator errorCode:errorCode];
            }];
            return;
        }
        if ((self.state & AUTHENTICATE_DONE) == 0) {
            return;
        }
    }

    //
    // Work step: get the authenticators.
    //
    if ((self.work & GET_AUTHENTICATORS) != 0) {
        if ((self.state & GET_AUTHENTICATORS) == 0) {
            self.state |= GET_AUTHENTICATORS;
            TLFilter *filter = [[TLFilter alloc] init];
            [self.twinmeContext findAuthenticatorsWithFilter:filter withBlock:^(NSMutableArray<TLAuthenticator *> * _Nonnull authenticators) {
                    [self onGetAuthenticators:[authenticators copy]];
                }];
            return;
        }
        if ((self.state & GET_AUTHENTICATORS_DONE) == 0) {
            return;
        }
    }

    //
    // Work step: delete the selected authenticator.
    //
    if ((self.work & DELETE_AUTHENTICATOR) != 0 && authenticator) {
        if ((self.state & DELETE_AUTHENTICATOR) == 0) {
            self.state |= DELETE_AUTHENTICATOR;
            int64_t requestId = [self newOperation:DELETE_AUTHENTICATOR];
            [self.twinmeContext deleteAuthenticatorWithRequestId:requestId authenticator:authenticator];
            return;
        }
        if ((self.state & DELETE_AUTHENTICATOR_DONE) == 0) {
            return;
        }
    }

    //
    // Last Step
    //

    [self hideProgressIndicator];
}

- (void)onCreateAuthenticator:(nullable TLAuthenticator *)authenticator errorCode:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onCreateAuthenticator: %@ errorCode: %d", LOG_TAG, authenticator, errorCode);

    self.state |= CREATE_AUTHENTICATOR_DONE | AUTHENTICATE_DONE;
    self.challengeCode = nil;

    // A wrong challenge code or an expired request are expected errors: they are reported to the delegate only.
    if (errorCode != TLBaseServiceErrorCodeSuccess || !authenticator) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([(id)self.delegate respondsToSelector:@selector(onCreateAuthenticatorError:)]) {
                [(id<AuthenticateServiceDelegate>)self.delegate onCreateAuthenticatorError:errorCode];
            }
        });
        [self onOperation];
        return;
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        if ([(id)self.delegate respondsToSelector:@selector(onCreateAuthenticator:)]) {
            [(id<AuthenticateServiceDelegate>)self.delegate onCreateAuthenticator:authenticator];
        }
    });
    [self onOperation];
}

- (void)onAuthenticate:(nullable TLAuthenticator *)authenticator errorCode:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onCreateAuthenticator: %@ errorCode: %d", LOG_TAG, authenticator, errorCode);

    self.state |= AUTHENTICATE_DONE;
    self.challengeCode = nil;

    // A wrong challenge code or an expired request are expected errors: they are reported to the delegate only.
    if (errorCode != TLBaseServiceErrorCodeSuccess || !authenticator) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([(id)self.delegate respondsToSelector:@selector(onCreateAuthenticatorError:)]) {
                [(id<AuthenticateServiceDelegate>)self.delegate onCreateAuthenticatorError:errorCode];
            }
        });
        [self onOperation];
        return;
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        if ([(id)self.delegate respondsToSelector:@selector(onCreateAuthenticator:)]) {
            [(id<AuthenticateServiceDelegate>)self.delegate onCreateAuthenticator:authenticator];
        }
    });
    [self onOperation];
}

- (void)onGetAuthenticators:(nonnull NSArray<TLAuthenticator *> *)authenticators {
    DDLogVerbose(@"%@ onGetAuthenticators: %@", LOG_TAG, authenticators);

    self.state |= GET_AUTHENTICATORS_DONE;
    self.work &= ~GET_AUTHENTICATORS;

    dispatch_async(dispatch_get_main_queue(), ^{
        if ([(id)self.delegate respondsToSelector:@selector(onGetAuthenticators:)]) {
            [(id<AuthenticateServiceDelegate>)self.delegate onGetAuthenticators:authenticators];
        }
    });
    [self onOperation];
}

- (void)onDeleteAuthenticatorWithAuthenticatorId:(nonnull NSUUID *)authenticatorId {
    DDLogVerbose(@"%@ onDeleteAuthenticatorWithAuthenticatorId: %@", LOG_TAG, authenticatorId);

    self.state |= DELETE_AUTHENTICATOR_DONE;
    self.work &= ~DELETE_AUTHENTICATOR;
    self.authenticatorToDelete = nil;

    dispatch_async(dispatch_get_main_queue(), ^{
        if ([(id)self.delegate respondsToSelector:@selector(onDeleteAuthenticatorWithAuthenticatorId:)]) {
            [(id<AuthenticateServiceDelegate>)self.delegate onDeleteAuthenticatorWithAuthenticatorId:authenticatorId];
        }
    });
    [self onOperation];
}

- (void)onErrorWithOperationId:(int)operationId errorCode:(TLBaseServiceErrorCode)errorCode errorParameter:(nullable NSString *)errorParameter {
    DDLogVerbose(@"%@ onErrorWithOperationId: %d errorCode: %d errorParameter: %@",
                 LOG_TAG, operationId, errorCode, errorParameter);

    if (operationId == DELETE_AUTHENTICATOR) {
        self.state |= DELETE_AUTHENTICATOR_DONE;
        self.work &= ~DELETE_AUTHENTICATOR;
        self.authenticatorToDelete = nil;
    }

    [super onErrorWithOperationId:operationId errorCode:errorCode errorParameter:errorParameter];
}

@end
