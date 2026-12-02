#include "gfx.h"

gColor test_display_pixel(void);
#if defined(TEST_WIDGETS)
void test_app(void);
/* One white 24-bit pixel, with a 12-byte BMP core header. */
static const unsigned char white_pixel_bmp[] = {
    'B', 'M', 30, 0, 0, 0, 0, 0, 0, 0, 26, 0, 0, 0,
    12, 0, 0, 0, 1, 0, 1, 0, 1, 0, 24, 0,
    255, 255, 255, 0
};

#if !GWIN_NEED_WIDGET || !GDISP_NEED_MULTITHREAD || !GDISP_NEED_IMAGE_BMP || !GDISP_NEED_IMAGE_PNG || GDISP_NEED_IMAGE_GIF
#error Incorrect generated widget or image options
#endif
#elif defined(TEST_CORE)
#if GFX_USE_GWIN || GDISP_NEED_TEXT || GDISP_NEED_MULTITHREAD || GDISP_NEED_IMAGE
#error Incorrect core configuration
#endif
#elif defined(TEST_CUSTOM)
#if GDISP_PIXELFORMAT != GDISP_PIXELFORMAT_RGB565
#error Incorrect custom configuration
#endif
#endif

int main(void) {
    gfxInit();
    gdispDrawPixel(1, 1, GFX_BLACK);
    if (test_display_pixel() != GFX_BLACK)
        return 1;
#if defined(TEST_WIDGETS)
    test_app();
    gdispImage image;
    gdispImageInit(&image);
    if (gdispImageOpenMemory(&image, white_pixel_bmp) != GDISP_IMAGE_ERR_OK)
        return 1;
    gdispImageError result = gdispImageDraw(&image, 1, 1, 1, 1, 0, 0);
    gdispImageClose(&image);
    if (result != GDISP_IMAGE_ERR_OK)
        return 1;
#else
    gdispDrawPixel(1, 1, GFX_WHITE);
#endif
    return test_display_pixel() != GFX_WHITE;
}
