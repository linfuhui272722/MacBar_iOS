#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

void MBLog(NSString *fmt, ...);
NSString *MBLocalizedString(NSString *key);
void MBOpenSystemURL(NSString *urlString);

#ifdef __cplusplus
}
#endif
