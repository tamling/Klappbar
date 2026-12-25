// Temporary: a virtual external display that exists as long as this process runs.
#import <Cocoa/Cocoa.h>
@interface VDDescriptor : NSObject
@property dispatch_queue_t queue; @property NSString *name; @property unsigned maxPixelsWide, maxPixelsHigh, productID, vendorID, serialNum;
@property CGSize sizeInMillimeters;
@end
@interface VDMode : NSObject
- (instancetype)initWithWidth:(unsigned)w height:(unsigned)h refreshRate:(double)r;
@end
@interface VDSettings : NSObject
@property unsigned hiDPI; @property NSArray *modes;
@end
@interface VDDisplay : NSObject
- (instancetype)initWithDescriptor:(id)d; - (BOOL)applySettings:(id)s; @property (readonly) unsigned displayID;
@end
int main(int c, char **v) { @autoreleasepool {
  setbuf(stdout, NULL);
  VDDescriptor *d = [NSClassFromString(@"CGVirtualDisplayDescriptor") new];
  d.queue = dispatch_get_main_queue(); d.name = @"External"; d.maxPixelsWide = 1600; d.maxPixelsHigh = 900;
  d.sizeInMillimeters = CGSizeMake(600, 340); d.productID = 0x1234; d.vendorID = 0x3456; d.serialNum = 1;
  VDDisplay *x = [[NSClassFromString(@"CGVirtualDisplay") alloc] initWithDescriptor:(id)d];
  VDSettings *s = [NSClassFromString(@"CGVirtualDisplaySettings") new];
  s.hiDPI = 0; s.modes = @[[[NSClassFromString(@"CGVirtualDisplayMode") alloc] initWithWidth:1600 height:900 refreshRate:60]];
  printf("vdisplay %d id %u\n", [x applySettings:(id)s], x.displayID);
  CFRunLoopRun(); (void)[x description];
} return 0; }
