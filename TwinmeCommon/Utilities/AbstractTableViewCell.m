/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import <CocoaLumberjack.h>

#import "AbstractTableViewCell.h"

#import "Design.h"

#if 0
static const int ddLogLevel = DDLogLevelVerbose;
#else
static const int ddLogLevel = DDLogLevelWarning;
#endif

static CGFloat DESIGN_CONTAINER_WIDTH_INSET = 24;
static CGFloat DESIGN_CONTAINER_RADIUS = 20;
static CGFloat DESIGN_GLASS_BOTTOM_INSET = 20;

//
// Interface: AbstractTableViewCell
//

@interface AbstractTableViewCell()

@property (weak, nonatomic) IBOutlet NSLayoutConstraint *containerTopConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *containerLeadingConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *containerBottomConstraint;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *containerTrailingConstraint;
@property (weak, nonatomic) IBOutlet UIView *containerView;
@property (weak, nonatomic, nullable) IBOutlet NSLayoutConstraint *separatorViewHeightConstraint;
@property (nonatomic, strong, nullable) UIVisualEffectView *containerEffectView;
@property (nonatomic, strong, nullable) CAGradientLayer *containerGradientLayer;

@property (nonatomic) UIRectCorner containerCorners;
@property (nonatomic) CGFloat containerCornerRadius;

@property (nonatomic) BOOL addGlass;

@end

//
// Implementation: AbstractTableViewCell
//

#undef LOG_TAG
#define LOG_TAG @"AbstractTableViewCell"

@implementation AbstractTableViewCell

- (void)awakeFromNib {
    DDLogVerbose(@"%@ awakeFromNib", LOG_TAG);
    
    [super awakeFromNib];
    
    self.addGlass = NO;

    self.selectionStyle = UITableViewCellSelectionStyleNone;
    self.backgroundColor = [UIColor clearColor];
    self.contentView.backgroundColor = [UIColor clearColor];
        
    self.containerCornerRadius = DESIGN_CONTAINER_RADIUS;
    self.containerCorners = 0;
    
    self.containerView.translatesAutoresizingMaskIntoConstraints = NO;
    self.containerView.backgroundColor = [UIColor clearColor];
    self.containerView.clipsToBounds = YES;
    
    self.containerLeadingConstraint.constant *= Design.WIDTH_RATIO;
    self.containerTrailingConstraint.constant *= Design.WIDTH_RATIO;
    self.containerTopConstraint.constant *= Design.HEIGHT_RATIO;
    self.containerBottomConstraint.constant *= Design.HEIGHT_RATIO;
    
    self.separatorViewHeightConstraint.constant = Design.SEPARATOR_HEIGHT;
    self.separatorView.backgroundColor = Design.SEPARATOR_COLOR_GREY;
}

- (void)prepareForReuse {
    DDLogVerbose(@"%@ prepareForReuse", LOG_TAG);
    
    [super prepareForReuse];

    [self.containerGradientLayer removeFromSuperlayer];
    self.containerGradientLayer = nil;
    
    [self applyContainerPosition:AbstractTableViewCellContainerPositionNone];
    [self applyContainerDisplayMode:AbstractTableViewCellContainerDisplayModeFullWidth];
}

- (void)layoutSubviews {
    DDLogVerbose(@"%@ layoutSubviews", LOG_TAG);
    
    [super layoutSubviews];
    
    [self updateContainerMask];
    
    if (self.containerGradientLayer) {
        self.containerGradientLayer.frame = self.containerView.bounds;
    }

    if (self.containerEffectView) {
        self.containerEffectView.frame = [self.contentView convertRect:self.containerView.bounds fromView:self.containerView];
        [self updateGlassCorners];
    }
}

- (void)addGlassEffect {
    DDLogVerbose(@"%@ addGlassEffect", LOG_TAG);

    if (!self.addGlass) {
        self.addGlass = YES;

        if (@available(iOS 26.0, *)) {
            UIVisualEffect *containerEffect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
            self.containerEffectView = [[UIVisualEffectView alloc] initWithEffect:containerEffect];
            self.containerEffectView.userInteractionEnabled = NO;
            self.containerEffectView.clipsToBounds = NO;
            self.containerBottomConstraint.constant = MAX(self.containerBottomConstraint.constant,
                                                          DESIGN_GLASS_BOTTOM_INSET * Design.HEIGHT_RATIO);
            self.containerView.backgroundColor = [UIColor clearColor];
            [self.contentView insertSubview:self.containerEffectView belowSubview:self.containerView];
            [self setNeedsLayout];
        }
    }

}

#pragma mark - Public Methods

- (void)configureContainerWithBackgroundColor:(nonnull UIColor *)backgroundColor {
    DDLogVerbose(@"%@ configureContainerWithBackgroundColor: %@", LOG_TAG, backgroundColor);

    [self.containerGradientLayer removeFromSuperlayer];
    self.containerGradientLayer = nil;
    
    self.backgroundColor = [UIColor clearColor];
    self.contentView.backgroundColor = [UIColor clearColor];
    self.containerView.backgroundColor = self.containerEffectView ? [UIColor clearColor] : backgroundColor;
}

- (void)configureContainerWithGradient {
    DDLogVerbose(@"%@ configureContainerWithGradient", LOG_TAG);

    if (@available(iOS 26.0, *)) {
        self.containerView.backgroundColor = [UIColor clearColor];
        
        if (!self.containerGradientLayer) {
            CAGradientLayer *gradientLayer = [CAGradientLayer layer];
            gradientLayer.colors = @[(id)Design.CONTAINER_GRADIENT_COLOR_TOP.CGColor,
                                     (id)Design.CONTAINER_GRADIENT_COLOR_BOTTOM.CGColor];
            gradientLayer.startPoint = CGPointMake(0.5, 0.0);
            gradientLayer.endPoint = CGPointMake(0.5, 1.0);
            [self.containerView.layer insertSublayer:gradientLayer atIndex:0];
            self.containerGradientLayer = gradientLayer;
        }
        self.containerGradientLayer.frame = self.containerView.bounds;
    }
}

- (void)applyContainerDisplayMode:(AbstractTableViewCellContainerDisplayMode)displayMode {
    DDLogVerbose(@"%@ applyContainerDisplayMode: %ld", LOG_TAG, (long)displayMode);

    self.displayMode = displayMode;
    
    CGFloat value = displayMode == AbstractTableViewCellContainerDisplayModeInset ? DESIGN_CONTAINER_WIDTH_INSET * Design.WIDTH_RATIO : 0;
    self.containerLeadingConstraint.constant = value;
    self.containerTrailingConstraint.constant = value;
}

- (void)applyContainerPosition:(AbstractTableViewCellContainerPosition)position {
    DDLogVerbose(@"%@ applyContainerPosition: %ld", LOG_TAG, (long)position);
    
    switch (position) {
        case AbstractTableViewCellContainerPositionSingle:
            self.containerCorners = UIRectCornerAllCorners;
            self.separatorView.hidden = YES;
            break;
            
        case AbstractTableViewCellContainerPositionFirst:
            self.containerCorners = UIRectCornerTopLeft | UIRectCornerTopRight;
            break;
            
        case AbstractTableViewCellContainerPositionLast:
            self.containerCorners = UIRectCornerBottomLeft | UIRectCornerBottomRight;
            self.separatorView.hidden = YES;
            break;
            
        case AbstractTableViewCellContainerPositionMiddle:
        case AbstractTableViewCellContainerPositionNone:
        default:
            self.containerCorners = 0;
            self.separatorView.hidden = NO;
            break;
    }
        
    [self setNeedsLayout];
}

- (void)applyContainerPositionForRow:(NSInteger)row firstRow:(NSInteger)firstRow lastRow:(NSInteger)lastRow {
    DDLogVerbose(@"%@ applyContainerPositionForRow: %ld firstRow: %ld lastRow: %ld", LOG_TAG, (long)row, (long)firstRow, (long)lastRow);
    
    if (row < firstRow || row > lastRow || firstRow > lastRow) {
        [self applyContainerPosition:AbstractTableViewCellContainerPositionNone];
    } else if (firstRow == lastRow) {
        [self applyContainerPosition:AbstractTableViewCellContainerPositionSingle];
    } else if (row == firstRow) {
        [self applyContainerPosition:AbstractTableViewCellContainerPositionFirst];
    } else if (row == lastRow) {
        [self applyContainerPosition:AbstractTableViewCellContainerPositionLast];
    } else {
        [self applyContainerPosition:AbstractTableViewCellContainerPositionMiddle];
    }
}

- (CGFloat)getContainerWidth {
    DDLogVerbose(@"%@ getContainerWidth", LOG_TAG);
    
    return Design.DISPLAY_WIDTH - (self.containerLeadingConstraint.constant + self.containerTrailingConstraint.constant);
}

#pragma mark - Private Methods

- (void)updateContainerMask {
    DDLogVerbose(@"%@ updateContainerMask", LOG_TAG);
        
    if (self.containerCorners == 0 || self.containerCornerRadius <= 0 || CGRectIsEmpty(self.containerView.bounds)) {
        self.containerView.layer.mask = nil;
        return;
    }
    
    UIBezierPath *maskPath = [UIBezierPath bezierPathWithRoundedRect:self.containerView.bounds byRoundingCorners:self.containerCorners cornerRadii:CGSizeMake(self.containerCornerRadius, self.containerCornerRadius)];
    CAShapeLayer *maskLayer = nil;
    if ([self.containerView.layer.mask isKindOfClass:[CAShapeLayer class]]) {
        maskLayer = (CAShapeLayer *)self.containerView.layer.mask;
    } else {
        maskLayer = [CAShapeLayer layer];
        self.containerView.layer.mask = maskLayer;
    }
    
    maskLayer.frame = self.containerView.bounds;
    maskLayer.path = maskPath.CGPath;
}

- (void)updateGlassCorners {
    DDLogVerbose(@"%@ updateGlassCorners", LOG_TAG);

    if (!self.containerEffectView) {
        return;
    }

    self.containerEffectView.layer.mask = nil;
    self.containerEffectView.layer.cornerRadius = self.containerCorners == 0 ? 0 : self.containerCornerRadius;
    CACornerMask corners = 0;
    if (self.containerCorners & UIRectCornerTopLeft) {
        corners |= kCALayerMinXMinYCorner;
    }
    if (self.containerCorners & UIRectCornerTopRight) {
        corners |= kCALayerMaxXMinYCorner;
    }
    if (self.containerCorners & UIRectCornerBottomLeft) {
        corners |= kCALayerMinXMaxYCorner;
    }
    if (self.containerCorners & UIRectCornerBottomRight) {
        corners |= kCALayerMaxXMaxYCorner;
    }
    self.containerEffectView.layer.maskedCorners = corners;
}

@end
