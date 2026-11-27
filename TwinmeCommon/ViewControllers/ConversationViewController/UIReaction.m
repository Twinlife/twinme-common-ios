/*
 *  Copyright (c) 2023-2025 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import "UIReaction.h"

#import "Design.h"

//
// Implementation: UIReaction
//

@implementation UIReaction

- (instancetype)initWithReaction:(ReactionType)reactionType {
    
    self = [super init];
    
    if (self) {
        _reactionType = reactionType;
        _reactionTintColor = [UIColor clearColor];
        [self initImage];
    }
    return self;
}

- (instancetype)initWithDescriptorAnnotationValue:(int64_t)value {
    
    self = [super init];
    
    if (self) {
        _reactionTintColor = [UIColor clearColor];
        [self initTypeAndImage:value];
    }
    return self;
}

- (void)initTypeAndImage:(int64_t)value {
    
    switch (value) {
        case ReactionTypeLike:
            self.reactionType = ReactionTypeLike;
            self.reactionImage = [UIImage imageNamed:@"ReactionLike"];
            break;
            
        case ReactionTypeUnlike:
            self.reactionType = ReactionTypeUnlike;
            self.reactionImage = [UIImage imageNamed:@"ReactionUnlike"];
            break;
            
        case ReactionTypeLove:
            self.reactionType = ReactionTypeLove;
            self.reactionImage = [UIImage imageNamed:@"ReactionLove"];
            break;
            
        case ReactionTypeCry:
            self.reactionType = ReactionTypeCry;
            self.reactionImage = [UIImage imageNamed:@"ReactionCry"];
            break;
            
        case ReactionTypeFire:
            self.reactionType = ReactionTypeFire;
            self.reactionImage = [UIImage imageNamed:@"ReactionFire"];
            break;
            
        case ReactionTypeHunger:
            self.reactionType = ReactionTypeHunger;
            self.reactionImage = [UIImage imageNamed:@"ReactionHunger"];
            break;
            
        case ReactionTypeScreaming:
            self.reactionType = ReactionTypeScreaming;
            self.reactionImage = [UIImage imageNamed:@"ReactionScreaming"];
            break;
            
        case ReactionTypeSurprised:
            self.reactionType = ReactionTypeSurprised;
            self.reactionImage = [UIImage imageNamed:@"ReactionSurprised"];
            break;
            
        case ReactionTypeThanks:
            self.reactionType = ReactionTypeThanks;
            self.reactionImage = [UIImage imageNamed:@"ReactionThanks"];
            break;
            
        case ReactionTypeAngry:
            self.reactionType = ReactionTypeAngry;
            self.reactionImage = [UIImage imageNamed:@"ReactionAngry"];
            break;
            
        case ReactionTypeCelebration:
            self.reactionType = ReactionTypeCelebration;
            self.reactionImage = [UIImage imageNamed:@"ReactionCelebration"];
            break;
            
        case ReactionTypeApplause:
            self.reactionType = ReactionTypeApplause;
            self.reactionImage = [UIImage imageNamed:@"ReactionApplause"];
            break;
            
        default:
            self.reactionType = -1;
            self.reactionImage = [UIImage imageNamed:@"ReactionUnknown"];
            self.reactionTintColor = Design.BLACK_COLOR;
            break;
    }
}

- (void)initImage {
   
   switch (self.reactionType) {
       case ReactionTypeLike:
           self.reactionImage = [UIImage imageNamed:@"ReactionLike"];
           break;
           
       case ReactionTypeUnlike:
           self.reactionImage = [UIImage imageNamed:@"ReactionUnlike"];
           break;
           
       case ReactionTypeLove:
           self.reactionImage = [UIImage imageNamed:@"ReactionLove"];
           break;
           
       case ReactionTypeCry:
           self.reactionImage = [UIImage imageNamed:@"ReactionCry"];
           break;
           
       case ReactionTypeFire:
           self.reactionImage = [UIImage imageNamed:@"ReactionFire"];
           break;
           
       case ReactionTypeHunger:
           self.reactionImage = [UIImage imageNamed:@"ReactionHunger"];
           break;
           
       case ReactionTypeScreaming:
           self.reactionImage = [UIImage imageNamed:@"ReactionScreaming"];
           break;
           
       case ReactionTypeSurprised:
           self.reactionImage = [UIImage imageNamed:@"ReactionSurprised"];
           break;
           
       case ReactionTypeThanks:
           self.reactionImage = [UIImage imageNamed:@"ReactionThanks"];
           break;
           
       case ReactionTypeAngry:
           self.reactionImage = [UIImage imageNamed:@"ReactionAngry"];
           break;
           
       case ReactionTypeCelebration:
           self.reactionImage = [UIImage imageNamed:@"ReactionCelebration"];
           break;
           
       case ReactionTypeApplause:
           self.reactionImage = [UIImage imageNamed:@"ReactionApplause"];
           break;
           
       default:
           self.reactionImage = [UIImage imageNamed:@"ReactionUnknown"];
           self.reactionTintColor = Design.BLACK_COLOR;
           break;
   }
}


+ (nonnull UIImage *)getNotificationImageWithReactionType:(ReactionType)reactionType {
    
    if (reactionType < 0 || reactionType >= ReactionTypeCount) {
        return [UIImage imageNamed:@"ReactionUnknown"];
    }
    
    UIImage *reactionImage;
    
    switch (reactionType) {
        case ReactionTypeLike:
            reactionImage = [UIImage imageNamed:@"NotificationReactionLike"];
            break;
            
        case ReactionTypeUnlike:
            reactionImage = [UIImage imageNamed:@"NotificationReactionUnlike"];
            break;
            
        case ReactionTypeLove:
            reactionImage = [UIImage imageNamed:@"NotificationReactionLove"];
            break;
            
        case ReactionTypeCry:
            reactionImage = [UIImage imageNamed:@"NotificationReactionCry"];
            break;
            
        case ReactionTypeFire:
            reactionImage = [UIImage imageNamed:@"NotificationReactionFire"];
            break;
            
        case ReactionTypeHunger:
            reactionImage = [UIImage imageNamed:@"NotificationReactionHunger"];
            break;
            
        case ReactionTypeScreaming:
            reactionImage = [UIImage imageNamed:@"NotificationReactionScreaming"];
            break;
            
        case ReactionTypeSurprised:
            reactionImage = [UIImage imageNamed:@"NotificationReactionSurprised"];
            break;
            
        case ReactionTypeThanks:
            reactionImage = [UIImage imageNamed:@"NotificationReactionThanks"];
            break;
            
        case ReactionTypeAngry:
            reactionImage = [UIImage imageNamed:@"NotificationReactionAngry"];
            break;
            
        case ReactionTypeCelebration:
            reactionImage = [UIImage imageNamed:@"NotificationReactionCelebration"];
            break;
            
        case ReactionTypeApplause:
            reactionImage = [UIImage imageNamed:@"NotificationReactionApplause"];
            break;
            
        default:
            reactionImage = [UIImage imageNamed:@"ReactionUnknown"];
            break;
    }
    
    return reactionImage;
}

+ (nonnull UIColor *)getTintColorReactionType:(ReactionType)reactionType {
    
    if (reactionType < 0 || reactionType >= ReactionTypeCount) {
        return Design.BLACK_COLOR;
    }
    
    return [UIColor clearColor];
}

@end
