/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLAccountService.h>
#import <Twinlife/TLImageService.h>
#import <Twinlife/TLTwincodeOutboundService.h>
#import <Twinme/TLTwinmeContext.h>

#import "SubscriptionService.h"
#import "AbstractTwinmeService+Protected.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static const int GET_CURRENT_SUBSCRIPTION = 1 << 0;
static const int GET_CURRENT_SUBSCRIPTION_DONE = 1 << 1;
static const int GET_SUBSCRIPTION_TWINCODE = 1 << 2;
static const int GET_SUBSCRIPTION_TWINCODE_DONE = 1 << 3;
static const int GET_SUBSCRIPTION_IMAGE = 1 << 4;
static const int GET_SUBSCRIPTION_IMAGE_DONE = 1 << 5;
static const int CANCEL_SUBSCRIPTION = 1 << 6;
static const int CANCEL_SUBSCRIPTION_DONE = 1 << 7;

//
// Interface: SubscriptionService ()
//

@interface SubscriptionService ()

@property (nonatomic) int work;
@property (nonatomic, nullable) NSUUID *subscriptionTwincodeId;
@property (nonatomic, nullable) TLImageId *subscriptionImageId;
@property (nonatomic, nullable) NSString *purchaseToken;
@property (nonatomic, nullable) TLTwincodeOutbound *subscriptionTwincode;

@end

//
// Interface: SubscriptionServiceServiceTwinmeContextDelegate
//

@interface SubscriptionServiceServiceTwinmeContextDelegate : AbstractTwinmeContextDelegate

- (instancetype)initWithService:(SubscriptionService *)service;

@end

//
// Implementation: SubscriptionServiceServiceTwinmeContextDelegate
//

#undef LOG_TAG
#define LOG_TAG @"SubscriptionServiceServiceTwinmeContextDelegate"

@implementation SubscriptionServiceServiceTwinmeContextDelegate

- (instancetype)initWithService:(SubscriptionService *)service {
    DDLogVerbose(@"%@ initWithService: %@", LOG_TAG, service);
    
    self = [super initWithService:service];
    return self;
}

@end

//
// Implementation: SubscriptionService
//

#undef LOG_TAG
#define LOG_TAG @"SubscriptionService"

@implementation SubscriptionService

- (nullable instancetype)initWithTwinmeContext:(nonnull TLTwinmeContext *)twinmeContext delegate:(nonnull id <SubscriptionServiceDelegate>)delegate {
    DDLogVerbose(@"%@ initWithTwinmeContext: %@ delegate: %@", LOG_TAG, twinmeContext, delegate);
    
    self = [super initWithTwinmeContext:twinmeContext tag:LOG_TAG delegate:delegate];
    
    if (self) {
        self.twinmeContextDelegate = [[SubscriptionServiceServiceTwinmeContextDelegate alloc] initWithService:self];
        [self.twinmeContext addDelegate:self.twinmeContextDelegate];
    }
    
    return self;
}

- (void)onTwinlifeOnline {
    DDLogVerbose(@"%@ onTwinlifeOnline", LOG_TAG);

    if (self.restarted) {
        self.restarted = NO;
        if ((self.state & GET_SUBSCRIPTION_TWINCODE) != 0 &&
            (self.state & GET_SUBSCRIPTION_TWINCODE_DONE) == 0) {
            self.state &= ~GET_SUBSCRIPTION_TWINCODE;
        }
        if ((self.state & GET_SUBSCRIPTION_IMAGE) != 0 &&
            (self.state & GET_SUBSCRIPTION_IMAGE_DONE) == 0) {
            self.state &= ~GET_SUBSCRIPTION_IMAGE;
        }
        if ((self.state & GET_CURRENT_SUBSCRIPTION) != 0 &&
            (self.state & GET_CURRENT_SUBSCRIPTION_DONE) == 0) {
            self.state &= ~GET_CURRENT_SUBSCRIPTION;
        }
    }

    [super onTwinlifeOnline];
}

- (void)getCurrentSubscription {
    DDLogVerbose(@"%@ getCurrentSubscription", LOG_TAG);
    
    self.work |= GET_CURRENT_SUBSCRIPTION;
    self.state &= ~(GET_CURRENT_SUBSCRIPTION | GET_CURRENT_SUBSCRIPTION_DONE);
    [self showProgressIndicator];
    [self startOperation];
}

- (void)getSubscriptionImageWithTwincodeId:(nonnull NSUUID *)twincodeId {
    DDLogVerbose(@"%@ getSubscriptionImageWithTwincodeId: %@", LOG_TAG, twincodeId);

    self.subscriptionTwincodeId = twincodeId;
    self.subscriptionImageId = nil;
    self.state &= ~(GET_SUBSCRIPTION_TWINCODE | GET_SUBSCRIPTION_TWINCODE_DONE |
                    GET_SUBSCRIPTION_IMAGE | GET_SUBSCRIPTION_IMAGE_DONE);
    [self startOperation];
}

- (void)cancelSubscription:(nonnull NSString *)purchaseToken {
    DDLogVerbose(@"%@ cancelSubscription: %@", LOG_TAG, purchaseToken);
    
    self.purchaseToken = purchaseToken;
    
    self.work |= CANCEL_SUBSCRIPTION;
    self.state &= ~(CANCEL_SUBSCRIPTION | CANCEL_SUBSCRIPTION_DONE);
    [self showProgressIndicator];
    [self startOperation];
}

- (void)onOperation {
    DDLogVerbose(@"%@ onOperation", LOG_TAG);
    
    if (!self.isTwinlifeReady) {
        return;
    }

    if (self.subscriptionTwincodeId) {
        if ((self.state & GET_SUBSCRIPTION_TWINCODE) == 0) {
            self.state |= GET_SUBSCRIPTION_TWINCODE;
            [[self.twinmeContext getTwincodeOutboundService] getTwincodeWithTwincodeId:self.subscriptionTwincodeId refreshPeriod:0
                withBlock:^(TLBaseServiceErrorCode errorCode, TLTwincodeOutbound *twincodeOutbound) {
                    [self onGetTwincode:twincodeOutbound errorCode:errorCode];
                }];
            return;
        }
        if ((self.state & GET_SUBSCRIPTION_TWINCODE_DONE) == 0) {
            return;
        }
    }

    if (self.subscriptionImageId) {
        if ((self.state & GET_SUBSCRIPTION_IMAGE) == 0) {
            self.state |= GET_SUBSCRIPTION_IMAGE;
            [[self.twinmeContext getImageService] getImageWithImageId:self.subscriptionImageId kind:TLImageServiceKindThumbnail
                withBlock:^(TLBaseServiceErrorCode errorCode, UIImage *image) {
                    [self onGetImage:image errorCode:errorCode];
                }];
            return;
        }
        if ((self.state & GET_SUBSCRIPTION_IMAGE_DONE) == 0) {
            return;
        }
    }
        
    if ((self.work & GET_CURRENT_SUBSCRIPTION) != 0) {
        if ((self.state & GET_CURRENT_SUBSCRIPTION) == 0) {
            self.state |= GET_CURRENT_SUBSCRIPTION;
            
            [[self.twinmeContext getAccountService] getCurrentSubscriptionWithBlock:^(TLBaseServiceErrorCode errorCode, TLSubscription *subscription) {
                [self onGetCurrentSubscription:subscription errorCode:errorCode];
            }];
            return;
        }
        if ((self.state & GET_CURRENT_SUBSCRIPTION_DONE) == 0) {
            return;
        }
    }
    
    if ((self.work & CANCEL_SUBSCRIPTION) != 0) {
        if ((self.state & CANCEL_SUBSCRIPTION) == 0) {
            self.state |= CANCEL_SUBSCRIPTION;
            
            [[self.twinmeContext getAccountService] cancelFeatureWithMerchant:TLMerchantIdentificationTypeExternal purchaseToken:self.purchaseToken purchaseOrderId:@"" withBlock:^(TLBaseServiceErrorCode errorCode, TLSubscription *subscription) {
                [self onCancelFeature:errorCode subscription:subscription];
            }];
            return;
        }
        if ((self.state & CANCEL_SUBSCRIPTION_DONE) == 0) {
            return;
        }
    }
    
    //
    // Last Step
    //
    
    [self hideProgressIndicator];
}

- (void)onGetCurrentSubscription:(nullable TLSubscription *)subscription errorCode:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onGetCurrentSubscription: %@ errorCode: %d", LOG_TAG, subscription, errorCode);
    
    if (errorCode == TLBaseServiceErrorCodeTwinlifeOffline) {
        self.restarted = YES;
        return;
    }
    
    self.state |= GET_CURRENT_SUBSCRIPTION_DONE;
    
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.delegate && [(id)self.delegate respondsToSelector:@selector(onGetCurrentSubscription:subscription:)]) {
            [(id<SubscriptionServiceDelegate>)self.delegate onGetCurrentSubscription:errorCode subscription:subscription];
        }
    });
    [self onOperation];
}

- (void)onCancelFeature:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription {
    DDLogVerbose(@"%@ onCancelFeature: %d subscription: %@", LOG_TAG, errorCode, subscription);
    
    // When we are offline or failed to send the request, we must retry.
    if (errorCode == TLBaseServiceErrorCodeTwinlifeOffline) {

        self.restarted = YES;
        return;
    }

    self.state |= CANCEL_SUBSCRIPTION_DONE;
    dispatch_async(dispatch_get_main_queue(), ^{
        [(id<SubscriptionServiceDelegate>)self.delegate onCancelSubscription:errorCode subscription:subscription];
    });

    // When we cancel a subscription PRO, remove the twincode and its image from the local cache.
    if (errorCode == TLBaseServiceErrorCodeSuccess && self.subscriptionTwincode) {
        [[self.twinmeContext getTwincodeOutboundService] evictWithTwincode:self.subscriptionTwincode];
    }
    [self onOperation];
}

- (void)onGetTwincode:(nullable TLTwincodeOutbound *)twincodeOutbound errorCode:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onGetTwincode: %@ errorCode: %d", LOG_TAG, twincodeOutbound, errorCode);

    if (errorCode == TLBaseServiceErrorCodeTwinlifeOffline) {
        self.restarted = YES;
        return;
    }

    self.state |= GET_SUBSCRIPTION_TWINCODE_DONE;
    
    self.subscriptionTwincode = twincodeOutbound;
    
    if (errorCode == TLBaseServiceErrorCodeSuccess && twincodeOutbound.avatarId) {
        TLImageId *imageId = twincodeOutbound.avatarId;
        UIImage *image = [[self.twinmeContext getImageService]getCachedImageWithImageId:imageId kind:TLImageServiceKindThumbnail];
        if (image) {
            self.state |= GET_SUBSCRIPTION_IMAGE | GET_SUBSCRIPTION_IMAGE_DONE;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.delegate && [(id)self.delegate respondsToSelector:@selector(onGetSubscriptionImage:)]) {
                    [(id<SubscriptionServiceDelegate>)self.delegate onGetSubscriptionImage:image];
                }
            });
        } else {
            self.subscriptionImageId = imageId;
        }
    }
    [self onOperation];
}

- (void)onGetImage:(nullable UIImage *)image errorCode:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onGetImage: %@ errorCode: %d", LOG_TAG, image, errorCode);

    if (errorCode == TLBaseServiceErrorCodeTwinlifeOffline) {
        self.restarted = YES;
        return;
    }

    self.state |= GET_SUBSCRIPTION_IMAGE_DONE;
    if (image) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.delegate && [(id)self.delegate respondsToSelector:@selector(onGetSubscriptionImage:)]) {
                [(id<SubscriptionServiceDelegate>)self.delegate onGetSubscriptionImage:image];
            }
        });
    }
    [self onOperation];
}

@end
