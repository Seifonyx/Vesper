// Your Library's rows: the Kit's corners on a cover, one picture style for folders and Local Files (graphite with a
// starlight glyph, where Spotify's were grey and blue), and no lines between rows, as on Home and Search.
//
// Tree (a folder's page recorded on the owner's phone, 3 December 2026): the swipeable cell container holds a view
// named for the kind of row (id=Playlist.Row.Library, id=Folder.Row.Library...), in it the artwork's holder
// (id=Artwork.Row.Library, 64 x 64) and the item's name, the first label of the row.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Settings/SGSheetStyle.h"
#import "Library.h"

static char kThumbKey, kCoverKey, kNameKey, kPictureKey;

// Spotify gives a cover a square corner and an artist's picture a circle. Only the square becomes the Kit's.
static void roundCorners(UIView *artwork, CGFloat radius) {
    if (!artwork) return;
    CGFloat side = MIN(artwork.bounds.size.width, artwork.bounds.size.height);
    CALayer *layer = artwork.layer;
    if (side < 1 || layer.cornerRadius >= side / 2 - 0.5) return;
    if (layer.cornerRadius != radius) layer.cornerRadius = radius;
    if (layer.cornerCurve != kCACornerCurveContinuous) layer.cornerCurve = kCACornerCurveContinuous;
    if (!layer.masksToBounds) layer.masksToBounds = YES;
}

// The kind of row an artwork is in, by the identifier of the view around it.
static NSString *kindOf(UIView *artwork, UIView *cell) {
    for (UIView *view = artwork.superview; view && view != cell; view = view.superview) {
        if ([view.accessibilityIdentifier hasSuffix:@".Row.Library"]) return view.accessibilityIdentifier;
    }
    return nil;
}

// The glyph an item's picture is drawn with, nil for one that keeps its cover. Local Files is known by its name, as it
// is where it can be hidden (LibraryHide.h).
static NSString *glyphFor(UIView *artwork, UIView *cell) {
    if ([kindOf(artwork, cell) isEqualToString:@"Folder.Row.Library"]) return @"folder";
    UILabel *name = (UILabel *)SGRFindByIdentifier(cell, @"Encore.Label-internal", &kNameKey);
    return [name isKindOfClass:UILabel.class] && [name.text isEqualToString:@"Local Files"] ? @"music.note" : nil;
}

static void draw(UIView *artwork, UIView *cell) {
    if (!artwork) return;
    UIImageView *picture = objc_getAssociatedObject(artwork, &kPictureKey);
    NSString *glyph = glyphFor(artwork, cell);
    CGFloat side = MIN(artwork.bounds.size.width, artwork.bounds.size.height);
    if (!glyph || side < 1) {
        if (!picture.hidden) picture.hidden = YES;
        return;
    }
    if (!picture) {
        picture = [UIImageView new];
        picture.backgroundColor = SGRGraphite();
        picture.tintColor = SGStarlight();
        picture.contentMode = UIViewContentModeCenter;
        picture.accessibilityElementsHidden = YES;
        picture.accessibilityIdentifier = @"vesper.library.picture";
        objc_setAssociatedObject(artwork, &kPictureKey, picture, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        // The row may be given to another item: its cover arriving is looked at again, now and once its name is set.
        for (UIView *view in artwork.subviews) {
            if (![view isKindOfClass:UIImageView.class]) continue;
            __weak UIView *weakArtwork = artwork, *weakCell = cell;
            SGRObserveImage((UIImageView *)view, ^(UIImageView *cover) {
                draw(weakArtwork, weakCell);
                dispatch_async(dispatch_get_main_queue(), ^{ draw(weakArtwork, weakCell); });
            });
        }
    }
    if (picture.superview != artwork || artwork.subviews.lastObject != picture) [artwork addSubview:picture];
    if (!CGRectEqualToRect(picture.frame, artwork.bounds)) picture.frame = artwork.bounds;
    UIImage *image = [UIImage systemImageNamed:glyph withConfiguration:
                      [UIImageSymbolConfiguration configurationWithPointSize:round(side * 0.34) weight:UIImageSymbolWeightMedium]];
    if (![picture.image isEqual:image]) picture.image = image;
    if (picture.hidden) picture.hidden = NO;

    static NSMutableSet<NSString *> *logged;
    if (!logged) logged = [NSMutableSet set];
    if ([logged containsObject:glyph]) return;
    [logged addObject:glyph];
    SGLog(@"redesign library: %@ drawn on a %.0f pt picture in %@", glyph, side, kindOf(artwork, cell) ?: @"a row without a kind");
}

static void style(UIView *cell) {
    UIView *thumb = SGRFindByIdentifier(cell, @"Artwork.Row.Library", &kThumbKey);
    UIView *cover = thumb ? nil : SGRFindByIdentifier(cell, @"Components.UI.CardLibrary.Artwork", &kCoverKey);
    if (thumb) roundCorners(thumb, SGRRadiusThumb);
    else roundCorners(cover, SGRRadiusCover);
    draw(thumb ?: cover, cell);

    // The first cell that held an artwork, so the line says what was found rather than what had not loaded yet.
    static BOOL logged;
    if (!logged && thumb && thumb.bounds.size.width > 1) {
        logged = YES;
        SGLog(@"redesign library: rows styled, first cell %@, thumbnail %@ at r=%.1f",
              NSStringFromCGSize(cell.bounds.size), NSStringFromCGSize(thumb.bounds.size), thumb.layer.cornerRadius);
    }
}

%hook _TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer
- (void)layoutSubviews {
    %orig;
    style((UIView *)self);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer"]);
}
