/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import "AbstractTwinmeService.h"

//
// Protocol: SubscriptionServiceDelegate
//

@class TLSubscription;

@protocol SubscriptionServiceDelegate <AbstractTwinmeDelegate>

@optional - (void)onGetCurrentSubscription:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription;

@optional - (void)onGetSubscriptionImage:(nonnull UIImage *)image;

@optional - (void)onCancelSubscription:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription;

@end

//
// Interface: SubscriptionService
//

@interface SubscriptionService : AbstractTwinmeService

- (nullable instancetype)initWithTwinmeContext:(nonnull TLTwinmeContext *)twinmeContext delegate:(nonnull id<SubscriptionServiceDelegate>)delegate;

- (void)getCurrentSubscription;

- (void)getSubscriptionImageWithTwincodeId:(nonnull NSUUID *)twincodeId;

- (void)cancelSubscription:(nonnull NSString *)purchaseToken;

@end
