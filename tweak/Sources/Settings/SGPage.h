// The base of every page of the mod's, pushable onto Spotify's own navigation stack.
#import <UIKit/UIKit.h>

@interface SGPage : UITableViewController
// The page's name, large in Vesper's lettering, over its rows; the bar's own small title comes in once it has scrolled
// away. Off where a page draws its own title or has something else in the bar. Set before the view loads.
@property (nonatomic) BOOL hidesBigTitle;
@property (nonatomic, readonly) UILabel *bigTitle;
@end

// Registers SGPage as one of Spotify's pages; called once, from the settings hook's %ctor.
void SGRegisterPages(void);
// Pushes the page if it can go on Spotify's stack, presents it otherwise.
void SGShowPage(UIViewController *owner, UIViewController *page);
// Mod Settings, pushed onto the selected tab's stack; `source` is any view on the tab bar.
void SGOpenModSettings(UIView *source);
