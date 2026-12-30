// Your Library's rows: the Kit's corners on a cover, one picture style for folders and Local Files (graphite with a
// starlight glyph, where Spotify's were grey and blue), and no lines between rows, as on Home and Search.
//
// Tree (a folder's page recorded on the owner's phone, 3 December 2026): the swipeable cell container holds a view
// named for the kind of row (id=Playlist.Row.Library), in it the artwork's holder (id=Artwork.Row.Library, 64 x 64) and
// the item's name. Only playlists were recorded: on the phone a folder's row and Local Files' have no artwork of that
// name (0.63.0.9's log, 29 December), so the picture is looked for by the other name in Spotify's binary
// (Components.UI.RowLibrary.Artwork), then as the square at the row's leading edge. The log says what each kind had.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Settings/SGSheetStyle.h"
#import "Library.h"

static char kThumbKey, kRowArtworkKey, kCoverKey, kPictureKey, kAgainKey;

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

// The kind of row a cell shows ("Folder.Row.Library"): the identifier around the artwork, else any in the cell.
static NSString *kindOf(UIView *artwork, UIView *cell) {
    for (UIView *view = artwork.superview; view; view = view.superview) {
        if ([view.accessibilityIdentifier hasSuffix:@".Row.Library"]) return view.accessibilityIdentifier;
        if (view == cell) break;
    }
    __block NSString *kind = nil;
    SGForEachView(cell, ^(UIView *view) {
        NSString *identifier = view.accessibilityIdentifier;
        if (!kind && [identifier hasSuffix:@".Row.Library"] && ![identifier isEqualToString:@"Artwork.Row.Library"]) kind = identifier;
    });
    return kind;
}

// The square at a row's leading edge, nearest the row first. Hidden views are left out with all they hold: a row keeps
// 48 pt buttons it isn't showing.
static UIView *leadingSquare(UIView *cell) {
    if (cell.bounds.size.height > 130) return nil;
    NSMutableArray<UIView *> *queue = [cell.subviews mutableCopy];
    for (NSUInteger i = 0; i < queue.count; i++) {
        UIView *view = queue[i];
        if (view.hidden || view.alpha < 0.01) continue;
        CGSize size = view.bounds.size;
        if (size.width >= 40 && size.width <= 100 && fabs(size.width - size.height) < 1) {
            CGFloat x = [view convertRect:view.bounds toView:cell].origin.x;
            if (x > 4 && x < 32) return view;
        }
        [queue addObjectsFromArray:view.subviews];
    }
    return nil;
}

static BOOL isLocalFiles(UIView *cell) {
    __block BOOL found = NO;
    SGForEachView(cell, ^(UIView *view) {
        if (!found && [view isKindOfClass:UILabel.class]) found = [((UILabel *)view).text isEqualToString:@"Local Files"];
    });
    return found;
}

// The glyph an item's picture is drawn with, nil for one that keeps its cover. Local Files is known by its name, as it
// is where it can be hidden (LibraryHide.h).
static NSString *glyphFor(UIView *artwork, UIView *cell) {
    if ([kindOf(artwork, cell) isEqualToString:@"Folder.Row.Library"]) return @"folder";
    return isLocalFiles(cell) ? @"music.note" : nil;
}

// What a row of each kind is made of, once a kind: the identifiers in it, never an item's name.
static void noteKind(UIView *cell, UIView *artwork, NSString *foundBy) {
    static NSMutableSet<NSString *> *noted;
    static NSUInteger looked;
    if (++looked > 600) return;
    if (!noted) noted = [NSMutableSet set];
    NSString *kind = kindOf(artwork, cell) ?: @"no kind";
    if (isLocalFiles(cell)) kind = [kind stringByAppendingString:@" (Local Files)"];
    if (noted.count >= 12 || [noted containsObject:kind]) return;
    [noted addObject:kind];
    NSMutableOrderedSet<NSString *> *identifiers = [NSMutableOrderedSet orderedSet];
    SGForEachView(cell, ^(UIView *view) {
        if (view.accessibilityIdentifier.length && ![view.accessibilityIdentifier hasPrefix:@"Encore."]) [identifiers addObject:view.accessibilityIdentifier];
    });
    SGLog(@"redesign library: a row of %@, picture found by %@ (%@ %@); names in it: %@", kind, foundBy, NSStringFromClass(artwork.class),
          NSStringFromCGSize(artwork.bounds.size), [identifiers.array componentsJoinedByString:@", "]);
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
    NSString *foundBy = @"its name";
    if (!thumb) {
        thumb = SGRFindByIdentifier(cell, @"Components.UI.RowLibrary.Artwork", &kRowArtworkKey);
        foundBy = @"its other name";
    }
    UIView *cover = thumb ? nil : SGRFindByIdentifier(cell, @"Components.UI.CardLibrary.Artwork", &kCoverKey);
    if (!thumb && !cover) {
        thumb = leadingSquare(cell);
        foundBy = @"its place";
    }
    if (thumb) roundCorners(thumb, SGRRadiusThumb);
    else roundCorners(cover, SGRRadiusCover);
    draw(thumb ?: cover, cell);
    if (thumb || cell.bounds.size.height <= 130) noteKind(cell, thumb, thumb ? foundBy : @"nothing");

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
    UIView *cell = (UIView *)self;
    style(cell);
    // Spotify may name the row after laying it out, with no layout of the cell to follow: looked at once more.
    if (objc_getAssociatedObject(cell, &kAgainKey)) return;
    objc_setAssociatedObject(cell, &kAgainKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakCell = cell;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *later = weakCell;
        if (!later) return;
        objc_setAssociatedObject(later, &kAgainKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        style(later);
    });
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    SGRequireClasses(@[@"_TtC21YourLibrary_CommonKit47YourLibrarySwipeableCollectionViewCellContainer"]);
}
