/*
 *  Copyright (c) 2022-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import <CocoaLumberjack.h>

#import <Twinlife/TLAccountService.h>
#import <Twinlife/TLTwincodeOutboundService.h>

#import <Twinme/TLTwinmeContext.h>

#import "InAppSubscriptionService.h"
#import "AbstractTwinmeService+Protected.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static const int CANCEL_FEATURE = 1 << 0;
static const int CANCEL_FEATURE_DONE = 1 << 1;
static const int SUBSCRIBE_FEATURE = 1 << 2;
static const int SUBSCRIBE_FEATURE_DONE = 1 << 3;
static const int GET_SUBSCRIPTION_TWINCODE = 1 << 4;
static const int GET_SUBSCRIPTION_TWINCODE_DONE = 1 << 5;
static const int GET_SUBSCRIPTION_IMAGE = 1 << 6;
static const int GET_SUBSCRIPTION_IMAGE_DONE = 1 << 7;

//
// Interface: InAppSubscriptionService ()
//

@class InAppSubscriptionServiceTwinmeContextDelegate;

@interface InAppSubscriptionService ()

@property (readonly, nullable) NSUUID *subscriptionTwincodeId;
@property (nullable) TLImageId *subscriptionImageId;
@property (nonatomic, nullable) NSString *productId;
@property (nonatomic, nullable) NSString *purchaseToken;
@property (nonatomic, nullable) NSString *purchaseOrderId;
@property (nonatomic, nullable) TLTwincodeOutbound *subscriptionTwincode;

@property (nonatomic) int work;

- (void)onOperation;

- (void)onSubscribeFeature:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription;

@end

//
// Interface: InAppSubscriptionServiceTwinmeContextDelegate
//

@interface InAppSubscriptionServiceTwinmeContextDelegate : AbstractTwinmeContextDelegate

- (nonnull instancetype)initWithService:(nonnull InAppSubscriptionService *)service;

@end

//
// Implementation: InAppSubscriptionServiceTwinmeContextDelegate
//

#undef LOG_TAG
#define LOG_TAG @"InAppSubscriptionServiceTwinmeContextDelegate"

@implementation InAppSubscriptionServiceTwinmeContextDelegate

- (nonnull instancetype)initWithService:(nonnull InAppSubscriptionService *)service {
    DDLogVerbose(@"%@ initWithService: %@", LOG_TAG, service);

    self = [super initWithService:service];
    return self;
}

@end

//
// Implementation: InAppSubscriptionService
//

#undef LOG_TAG
#define LOG_TAG @"InAppSubscriptionService"

@implementation InAppSubscriptionService

- (nullable instancetype)initWithTwinmeContext:(nonnull TLTwinmeContext *)twinmeContext subscriptionTwincodeId:(nullable NSUUID *)subscriptionTwincodeId delegate:(nonnull id <InAppSubscriptionServiceDelegate>)delegate {
    DDLogVerbose(@"%@ initWithTwinmeContext: %@ subscriptionTwincodeId: %@ delegate: %@", LOG_TAG, twinmeContext, subscriptionTwincodeId, delegate);

    self = [super initWithTwinmeContext:twinmeContext tag:LOG_TAG delegate:delegate];
    
    if (self) {
        _subscriptionTwincodeId = subscriptionTwincodeId;
        self.twinmeContextDelegate = [[InAppSubscriptionServiceTwinmeContextDelegate alloc] initWithService:self];
        [self.twinmeContext addDelegate:self.twinmeContextDelegate];
    }
    return self;
}

- (void)onTwinlifeOnline {
    DDLogVerbose(@"%@ onTwinlifeOnline", LOG_TAG);
    
    if (self.restarted) {
        self.restarted = NO;
        
        if (((self.state & SUBSCRIBE_FEATURE) != 0 ) && ((self.state & SUBSCRIBE_FEATURE_DONE) == 0)) {
            self.state &= ~SUBSCRIBE_FEATURE;
        }
        if (((self.state & CANCEL_FEATURE) != 0 ) && ((self.state & CANCEL_FEATURE_DONE) == 0)) {
            self.state &= ~CANCEL_FEATURE;
        }
        if (((self.state & GET_SUBSCRIPTION_TWINCODE) != 0 ) && ((self.state & GET_SUBSCRIPTION_TWINCODE_DONE) == 0)) {
            self.state &= ~GET_SUBSCRIPTION_TWINCODE;
        }
        if (((self.state & GET_SUBSCRIPTION_IMAGE) != 0 ) && ((self.state & GET_SUBSCRIPTION_IMAGE_DONE) == 0)) {
            self.state &= ~GET_SUBSCRIPTION_IMAGE;
        }
    }

    [super onTwinlifeOnline];
}

- (void)subscribeFeature:(nonnull NSString*)productId purchaseToken:(nonnull NSString *)purchaseToken purchaseOrderId:(nonnull NSString *)purchaseOrderId {
    DDLogVerbose(@"%@ subscribeFeature: %@ purchaseToken: %@ purchaseOrderId: %@", LOG_TAG, productId, purchaseToken, purchaseOrderId);
    
    self.productId = productId;
    self.purchaseToken = purchaseToken;
    self.purchaseOrderId = purchaseOrderId;
    
    self.work |= SUBSCRIBE_FEATURE;
    self.state &= ~(SUBSCRIBE_FEATURE | SUBSCRIBE_FEATURE_DONE);
    [self showProgressIndicator];
    [self startOperation];
}

- (void)cancelFeature:(nonnull NSString *)purchaseToken {
    DDLogVerbose(@"%@ cancelFeature: %@", LOG_TAG, purchaseToken);
    
    self.purchaseToken = purchaseToken;
    
    self.work |= CANCEL_FEATURE;
    self.state &= ~(CANCEL_FEATURE | CANCEL_FEATURE_DONE);
    [self showProgressIndicator];
    [self startOperation];
}

#pragma mark - Private methods

- (void)onSubscribeFeature:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription {
    DDLogVerbose(@"%@ onSubscribeFeature: %d subscription: %@", LOG_TAG, errorCode, subscription);
    
    // When we are offline or failed to send the request, we must retry.
    if (errorCode == TLBaseServiceErrorCodeTwinlifeOffline) {

        self.restarted = YES;
        return;
    }

    self.state |= SUBSCRIBE_FEATURE_DONE;
    // Query the account service from the twinlife executor thread, not from the main UI thread.
    BOOL isSubscribed = errorCode == TLBaseServiceErrorCodeSuccess && [[self.twinmeContext getAccountService] isFeatureSubscribedWithName:@"group-call"];
    dispatch_async(dispatch_get_main_queue(), ^{
        if (errorCode == TLBaseServiceErrorCodeSuccess) {
            if (isSubscribed) {
                [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscribeSuccess];
            } else {
                [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscribeCancel];
            }
        } else {
            [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscribeFailed:errorCode];
        }
    });
}

- (void)onCancelFeature:(TLBaseServiceErrorCode)errorCode subscription:(nullable TLSubscription *)subscription {
    DDLogVerbose(@"%@ onCancelFeature: %d subscription: %@", LOG_TAG, errorCode, subscription);
    
    // When we are offline or failed to send the request, we must retry.
    if (errorCode == TLBaseServiceErrorCodeTwinlifeOffline) {

        self.restarted = YES;
        return;
    }

    self.state |= CANCEL_FEATURE_DONE;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (errorCode == TLBaseServiceErrorCodeSuccess) {
            if ([[self.twinmeContext getAccountService] isFeatureSubscribedWithName:@"group-call"]) {
                [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscribeSuccess];
            } else {
                [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscribeCancel];
            }
        } else {
            [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscribeFailed:errorCode];
        }
    });

    // When we cancel a subscription PRO, remove the twincode and its image from the local cache.
    if (errorCode == TLBaseServiceErrorCodeSuccess && self.subscriptionTwincode) {
        [[self.twinmeContext getTwincodeOutboundService] evictWithTwincode:self.subscriptionTwincode];
    }
}

- (void)onOperation {
    DDLogVerbose(@"%@ onOperation", LOG_TAG);
    
    if (!self.isTwinlifeReady) {
        return;
    }
    
    // If there is a subscription twincode  get that twincode to get the thumbnail and use it if we have it.
    if (self.subscriptionTwincodeId) {
        if ((self.state & GET_SUBSCRIPTION_TWINCODE) == 0) {
            self.state |= GET_SUBSCRIPTION_TWINCODE;
            
            [[self.twinmeContext getTwincodeOutboundService] getTwincodeWithTwincodeId:self.subscriptionTwincodeId refreshPeriod:0 withBlock:^(TLBaseServiceErrorCode errorCode, TLTwincodeOutbound *twincodeOutbound) {
                [self onGetTwincode:twincodeOutbound errorCode:errorCode];
            }];
            return;
        }
        if ((self.state & GET_SUBSCRIPTION_TWINCODE_DONE) == 0) {
            return;
        }
    }

    //
    // Optional step to get the subscription image from the server.
    //
    if (self.subscriptionImageId) {
        if ((self.state & GET_SUBSCRIPTION_IMAGE) == 0) {
            self.state |= GET_SUBSCRIPTION_IMAGE;
            
            TLImageService *imageService = [self.twinmeContext getImageService];
            [imageService getImageWithImageId:self.subscriptionImageId kind:TLImageServiceKindThumbnail withBlock:^(TLBaseServiceErrorCode errorCode, UIImage *image) {
                [self onGetImage:image errorCode:errorCode];
            }];
            return;
        }
        if ((self.state & GET_SUBSCRIPTION_IMAGE_DONE) == 0) {
            return;
        }
    }
    
    if ((self.work & SUBSCRIBE_FEATURE) != 0) {
        if ((self.state & SUBSCRIBE_FEATURE) == 0) {
            self.state |= SUBSCRIBE_FEATURE;
            
            [[self.twinmeContext getAccountService] subscribeFeatureWithMerchant:TLMerchantIdentificationTypeApple purchaseProductId:self.productId purchaseToken:self.purchaseToken purchaseOrderId:self.purchaseOrderId withBlock:^(TLBaseServiceErrorCode errorCode, TLSubscription *subscription) {
                [self onSubscribeFeature:errorCode subscription:subscription];
            }];
            return;
        }
        if ((self.state & SUBSCRIBE_FEATURE_DONE) == 0) {
            return;
        }
    }
    
    if ((self.work & CANCEL_FEATURE) != 0) {
        if ((self.state & CANCEL_FEATURE) == 0) {
            self.state |= CANCEL_FEATURE;
            
            [[self.twinmeContext getAccountService] cancelFeatureWithMerchant:TLMerchantIdentificationTypeExternal purchaseToken:self.purchaseToken purchaseOrderId:@"" withBlock:^(TLBaseServiceErrorCode errorCode, TLSubscription *subscription) {
                [self onCancelFeature:errorCode subscription:subscription];
            }];
            return;
        }
        if ((self.state & CANCEL_FEATURE_DONE) == 0) {
            return;
        }
    }
    
    //
    // Last Step
    //
    
    [self hideProgressIndicator];
}

- (void)onGetTwincode:(nullable TLTwincodeOutbound *)twincodeOutbound errorCode:(TLBaseServiceErrorCode)errorCode {
    DDLogVerbose(@"%@ onGetTwincode: %@ errorCode: %d", LOG_TAG, twincodeOutbound, errorCode);
    
    if (errorCode == TLBaseServiceErrorCodeTwinlifeOffline) {
        self.restarted = YES;
        return;
    }
    
    // Look in the image cache and load from database: we are running from twinlife executor and could
    // block while reading the database.
    self.state |= GET_SUBSCRIPTION_TWINCODE_DONE;
    self.subscriptionTwincode = twincodeOutbound;
    if (twincodeOutbound && errorCode == TLBaseServiceErrorCodeSuccess && self.delegate) {
        TLImageId *imageId = twincodeOutbound.avatarId;
        if (imageId) {
            TLImageService *imageService = [self.twinmeContext getImageService];
            UIImage *image = [imageService getCachedImageWithImageId:imageId kind:TLImageServiceKindThumbnail];
            if (image) {
                self.state |= GET_SUBSCRIPTION_IMAGE | GET_SUBSCRIPTION_IMAGE_DONE;
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (self.delegate && [(id)self.delegate respondsToSelector:@selector(onSubscriptionTwincode:image:)]) {
                        [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscriptionTwincode:twincodeOutbound image:image];
                    }
                });
            } else {
                self.subscriptionImageId = imageId;
            }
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
            if (self.delegate && [(id)self.delegate respondsToSelector:@selector(onSubscriptionTwincode:image:)]) {
                [(id<InAppSubscriptionServiceDelegate>)self.delegate onSubscriptionTwincode:self.subscriptionTwincode image:image];
            }
        });
    }
    [self onOperation];
}

@end
