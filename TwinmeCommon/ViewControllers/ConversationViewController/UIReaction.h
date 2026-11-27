/*
 *  Copyright (c) 2023-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

typedef NS_ENUM(NSInteger, ReactionType) {
    ReactionTypeLike = 0,
    ReactionTypeUnlike = 1,
    ReactionTypeLove = 2,
    ReactionTypeCry = 3,
    ReactionTypeHunger = 4,
    ReactionTypeSurprised = 5,
    ReactionTypeScreaming = 6,
    ReactionTypeFire = 7,
    ReactionTypeThanks = 8,
    ReactionTypeAngry = 9,
    ReactionTypeCelebration = 10,
    ReactionTypeApplause = 11,
    ReactionTypeCount = 12
};

//
// Interface: UIReaction
//

@interface UIReaction : NSObject

@property (nonatomic) ReactionType reactionType;
@property (nonatomic, nonnull) UIImage *reactionImage;
@property (nonatomic, nonnull) UIColor *reactionTintColor;

- (nonnull instancetype)initWithReaction:(ReactionType)reactionType;

- (nonnull instancetype)initWithDescriptorAnnotationValue:(int64_t)value;

+ (nonnull UIImage *)getNotificationImageWithReactionType:(ReactionType)reactionType;

+ (nonnull UIColor *)getTintColorReactionType:(ReactionType)reactionType;

@end
