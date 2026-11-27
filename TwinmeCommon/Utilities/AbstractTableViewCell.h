/*
 *  Copyright (c) 2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

//
// Enum: AbstractSettingsCellContainerPosition
//

typedef NS_ENUM(NSInteger, AbstractTableViewCellContainerPosition) {
    AbstractTableViewCellContainerPositionNone,
    AbstractTableViewCellContainerPositionSingle,
    AbstractTableViewCellContainerPositionFirst,
    AbstractTableViewCellContainerPositionMiddle,
    AbstractTableViewCellContainerPositionLast
};

typedef NS_ENUM(NSInteger, AbstractTableViewCellContainerDisplayMode) {
    AbstractTableViewCellContainerDisplayModeFullWidth,
    AbstractTableViewCellContainerDisplayModeInset
};

//
// Interface: AbstractTableViewCell
//

@interface AbstractTableViewCell : UITableViewCell

@property (weak, nonatomic, nullable) IBOutlet UIView *separatorView;
@property (nonatomic) AbstractTableViewCellContainerDisplayMode displayMode;

- (void)configureContainerWithBackgroundColor:(nonnull UIColor *)backgroundColor;

- (void)configureContainerWithGradient;

- (void)applyContainerDisplayMode:(AbstractTableViewCellContainerDisplayMode)displayMode;

- (void)applyContainerPosition:(AbstractTableViewCellContainerPosition)position;

- (void)applyContainerPositionForRow:(NSInteger)row firstRow:(NSInteger)firstRow lastRow:(NSInteger)lastRow;

- (CGFloat)getContainerWidth;

- (void)addGlassEffect;

@end
