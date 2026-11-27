/*
 *  Copyright (c) 2024 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 */

#import "AbstractTableViewCell.h"

//
// Interface: SettingsIconCell
//

@interface SettingsIconCell : AbstractTableViewCell

- (void)bindWithTitle:(NSString *)title icon:(UIImage *)icon textColor:(UIColor *)textColor iconTintColor:(UIColor *)iconTintColor hideSeparator:(BOOL)hideSeparator;

@end

