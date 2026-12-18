/*
 *  Copyright (c) 2015-2026 twinlife SA.
 *  SPDX-License-Identifier: AGPL-3.0-only
 *
 *  Contributors:
 *   Chedi Baccari (Chedi.Baccari@twinlife-systems.com)
 *   Christian Jacquemot (Christian.Jacquemot@twinlife-systems.com)
 *   Fabrice Trescartes (Fabrice.Trescartes@twin.life)
 *   Stephane Carrez (Stephane.Carrez@twin.life)
 */

#import "AbstractTwinmeViewController.h"

#import <Twinlife/TLConversationService.h>

static CGFloat DESIGN_IMAGE_VIEW_WIDTH = 360;
static CGFloat DESIGN_IMAGE_VIEW_HEIGHT = 420;
static CGFloat DESIGN_LIBRARY_VIEW_WIDTH = 150;
static CGFloat DESIGN_ADD_FILE_VIEW_WIDTH = 124;
static CGFloat DESIGN_PREVIEW_FILE_WIDTH = 290;
static CGFloat DESIGN_DELETE_ANIMATION_DURATION = 5; // s

static int64_t MINIMAL_RESOLUTION = 640;
static int64_t STANDARD_RESOLUTION = 1600;
static CGFloat MAX_COMPRESSION = 0.8f;

@protocol AsyncLoader;
@class TLContact;
//
// Protocol: DeleteActionDelegate
//

@class Item;

@protocol DeleteActionDelegate <NSObject>

- (void)deleteItem:(nonnull Item *)item;

- (void)deleteExpiredItem:(nonnull Item *)item;

@end

//
// Protocol: ImageActionDelegate
//

@class TLImageDescriptor;

@protocol ImageActionDelegate <NSObject>

- (void)fullscreenImageWithImageDescriptor:(nonnull TLImageDescriptor *)imageDescriptor thumbnail:(nonnull UIImage *)thumbnail isPeerItem:(BOOL)isPeerItem;

@end

//
// Protocol: VideoActionDelegate
//

@class TLVideoDescriptor;

@protocol VideoActionDelegate <NSObject>

- (void)fullscreenVideoWithVideoDescriptor:(nonnull TLVideoDescriptor *)videoDescriptor;

@end

//
// Protocol: AudioActionDelegate
//

@class TLAudioDescriptor;

@protocol AudioActionDelegate <NSObject>

- (void)readAudioDescriptor:(nonnull TLAudioDescriptor *)audioDescriptor;

@end

//
// Protocol: FileActionDelegate
//

@class TLFileDescriptor;

@protocol FileActionDelegate <NSObject>

- (void)openFileWithNamedFileDescriptor:(nonnull TLNamedFileDescriptor *)fileDescriptor;

- (void)openFileWithNamedFileDescriptorNotFound;

@end

//
// Protocol: GroupActionDelegate
//

@class TLInvitationDescriptor;

@protocol GroupActionDelegate <NSObject>

- (void)openGroupWithInvitationDescriptor:(nonnull TLInvitationDescriptor *)invitationDescriptor;

@end


//
// Protocol: CallActionDelegate
//

@class TLCallDescriptor;

@protocol CallActionDelegate <NSObject>

- (void)recallWithCallDescriptor:(nonnull TLCallDescriptor *)callDescriptor;

@end

//
// Protocol: TwincodeActionDelegate
//

@class TLTwincodeDescriptor;

@protocol TwincodeActionDelegate <NSObject>

- (void)openTwincodeDescriptor:(nonnull TLTwincodeDescriptor *)twincodeDescriptor;

@end


//
// Protocol: LinkActionDelegate
//

@protocol LinkActionDelegate <NSObject>

- (void)openLinkWithURL:(nonnull NSURL *)url;

@end

//
// Protocol: PollActionDelegate
//

@class TLPollDescriptor;
@class TLChoice;

@protocol PollActionDelegate <NSObject>

- (void)resultsPoll:(nonnull TLPollDescriptor *)pollDescriptor;

- (void)selectChoice:(nonnull TLChoice *)choice pollDescriptor:(nonnull TLPollDescriptor *)pollDescriptor votes:(nonnull NSDictionary<NSUUID *, NSArray<TLChoice *> *> *)votes;

@end

//
// Protocol: ShareContactActionDelegate
//

@class TLContactShareDescriptor;

@protocol ShareContactActionDelegate <NSObject>

- (void)openShareContactDescriptor:(nonnull TLContactShareDescriptor *)contactShareDescriptor;

- (void)openTwincodeDescriptorFromShareContact:(nonnull TLTwincodeDescriptor *)twincodeDescriptor;

@end

//
// Protocol: MenuActionDelegate
//

@class Item;

@protocol MenuActionDelegate <NSObject>

- (void)openMenu:(nonnull Item *)item;

- (void)closeMenu;

@end

//
// Protocol: ReplyViewDelegate
//

@protocol ReplyViewDelegate <NSObject>

- (void)closeReplyView;

@end

//
// Protocol: SelectItemDelegate
//

@protocol SelectItemDelegate <NSObject>

- (void)didSelectItem:(nonnull Item *)item;

@end

//
// Protocol: InfoItemDelegate
//

@protocol InfoItemDelegate <NSObject>

- (void)didTapInfoItem:(nonnull Item *)item;

@end

//
// Protocol: MenuItemDelegate
//

@protocol MenuItemDelegate <NSObject>

- (void)copyItemClick;

- (void)editItemClick;

- (void)deleteItemClick;

- (void)infoItemClick;

- (void)forwardItemClick;

- (void)replyItemClick;

- (void)saveItemClick;

- (void)shareItemClick;

- (void)selectMoreItemClick;

@end

//
// Protocol: AudioTrackViewDelegate
//

@protocol AudioTrackViewDelegate <NSObject>

- (void)audioTrackViewTouchEnd:(float)progress;

@end

//
// Protocol: ReactionViewDelegate
//

@protocol ReactionViewDelegate <NSObject>

- (void)openAnnotationViewWithDescriptorId:(nonnull TLDescriptorId *)descriptord;

@end

//
// Protocol:PreviewViewDelegate
//

#if defined(SKRED)
@class CLLocation;
#endif

@protocol PreviewViewDelegate <NSObject>

#if defined(TWINME_PLUS) || defined(SKRED) || defined(MYTWINLIFE_PLUS)
- (void)sendFile:(nonnull NSString *)filePath allowCopyFile:(BOOL)allowCopyFile expireTimeout:(int64_t)timeout;

- (void)sendImage:(nonnull NSString *)imagePath allowCopyFile:(BOOL)allowCopyFile expireTimeout:(int64_t)timeout;

- (void)sendVideo:(nonnull NSString *)videoPath allowCopyFile:(BOOL)allowCopyFile expireTimeout:(int64_t)timeout;

- (void)sendMediaCaption:(nonnull NSString *)text allowCopyText:(BOOL)allowCopyText expireTimeout:(int64_t)timeout;
#else
- (void)sendFile:(nonnull NSString *)filePath allowCopyFile:(BOOL)allowCopyFile;

- (void)sendImage:(nonnull NSString *)imagePath allowCopyFile:(BOOL)allowCopyFile;

- (void)sendVideo:(nonnull NSString *)videoPath allowCopyFile:(BOOL)allowCopyFile;

- (void)sendMediaCaption:(nonnull NSString *)text allowCopyText:(BOOL)allowCopyText;
#endif

#if defined(SKRED)
- (void)sendLocation:(double)latitudeDelta longitudeDelta:(double)longitudeDelta location:(nonnull CLLocation *)userLocation text:(nonnull NSString *)text allowCopyText:(BOOL)allowCopyText allowCopyFile:(BOOL)allowCopyFile expireTimeout:(int64_t)timeout;
#endif

@end

//
// Interface: ConversationViewController
//

#if defined(TWINME_PLUS) || defined(SKRED) || defined(MYTWINLIFE_PLUS)
@class CustomAppearance;
@class TLSpace;
#endif

#if defined(SKRED)
@class TLGeolocationDescriptor;

@protocol LocationActionDelegate <NSObject>

- (void)fullscreenMapWithGeolocationDescriptor:(nonnull TLGeolocationDescriptor *)locationDescriptor
                                        avatar:(nonnull UIImage *)avatar;

- (void)saveMapWithPath:(nonnull NSString *)path
 geolocationDescriptor:(nonnull TLGeolocationDescriptor *)geolocationDescriptor;

- (void)openMap:(nonnull TLGeolocationDescriptor *)locationDescriptor;

@end
#endif

@protocol TLOriginator;

@interface ConversationViewController : AbstractTwinmeViewController

#if defined(TWINME_PLUS) || defined(SKRED) || defined(MYTWINLIFE_PLUS)
@property (nonatomic, nonnull) TLSpace *space;
#endif

- (void)initWithContact:(nonnull id<TLOriginator>)contact;

- (void)scrollToDescriptor:(nonnull TLDescriptorId *)descriptorId;

- (CGFloat)getTopMarginWithMask:(int)mask item:(nonnull Item *)item;

- (CGFloat)getBottomMarginWithMask:(int)mask item:(nonnull Item *)item;

- (CGFloat)getRadiusWithMask:(int)mask;

- (nonnull UIImage *)getContactAvatarWithUUID:(nullable NSUUID *)peerTwincodeOutboundId;

#if defined(SKRED)
- (nonnull UIImage *)getContactAvatarForMap:(nullable NSUUID *)peerTwincodeOutboundId;
#endif

- (nonnull UIImage *)getIdentityAvatar;

- (BOOL)isUserVote:(nullable NSUUID *)peerTwincodeOutboundId;

- (nonnull UIImage *)getPollAvatarWithUUID:(nullable NSUUID *)peerTwincodeOutboundId;

- (BOOL)isSameDayWithDate1:(nonnull NSDate *)date1 date2:(nonnull NSDate *)date2;

#if defined(TWINME_PLUS) || defined(SKRED) || defined(MYTWINLIFE_PLUS)
- (void)pushFileWithPath:(nonnull NSString *)path type:(TLDescriptorType)type toBeDeleted:(BOOL)toBeDeleted
              allowCopy:(BOOL)allowCopy expireTimeout:(int64_t)timeout;
#else
- (void)pushFileWithPath:(nonnull NSString *)path type:(TLDescriptorType)type toBeDeleted:(BOOL)toBeDeleted allowCopy:(BOOL)allowCopy;
#endif

- (nonnull Item *)getSelectedItem;

- (BOOL)isMenuOpen;

- (BOOL)isSelectItemMode;

- (BOOL)displayPeerItemAvatar;

- (nonnull UIFont *)getMessageFont;

- (nonnull id<TLOriginator>)getOriginator;

- (void)updateInCall;

#if defined(SKRED)
- (BOOL)isViewAppearing;
#endif

#if defined(TWINME_PLUS) || defined(SKRED) || defined(MYTWINLIFE_PLUS)
- (nonnull CustomAppearance *)getCustomAppearance;
#endif

- (void)openMenuSendOptions;

- (void)resetVoiceRecorder;

- (void)startFromShareExtension;

- (void)initWiwhContactToShare:(nullable TLContact *)shareContact;

- (void)updateTableView;

@end
