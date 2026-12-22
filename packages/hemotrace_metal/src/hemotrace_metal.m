// Host side of the Metal photon kernel. The kernel source is passed in from
// Dart and compiled at run time, so no .metallib has to be bundled.
#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <stdint.h>
#include <string.h>

#define HT_EXPORT __attribute__((visibility("default"))) __attribute__((used))

// Floats per record; matches recordStride in Dart.
#define HT_STRIDE 8
// Photons per command buffer: short enough to stay clear of GPU watchdogs.
#define HT_BATCH 16384u

@interface HTContext : NSObject
@property(nonatomic) id<MTLDevice> device;
@property(nonatomic) id<MTLCommandQueue> queue;
@property(nonatomic) id<MTLComputePipelineState> pipeline;
@property(nonatomic) NSString *deviceName;
@end
@implementation HTContext
@end

static void ht_error(char *out, int length, NSString *message) {
  if (out && length > 0) strlcpy(out, message.UTF8String, (size_t)length);
}

HT_EXPORT void *ht_create(const char *source, char *error, int errorLength) {
  @autoreleasepool {
    HTContext *context = [HTContext new];
    context.device = MTLCreateSystemDefaultDevice();
    if (!context.device) {
      ht_error(error, errorLength, @"No Metal device");
      return NULL;
    }
    NSError *failure = nil;
    id<MTLLibrary> library =
        [context.device newLibraryWithSource:@(source) options:nil error:&failure];
    id<MTLFunction> function = [library newFunctionWithName:@"trace"];
    if (function) {
      context.pipeline =
          [context.device newComputePipelineStateWithFunction:function
                                                        error:&failure];
    }
    if (!context.pipeline) {
      ht_error(error, errorLength,
               failure.localizedDescription ?: @"Kernel not found");
      return NULL;
    }
    context.queue = [context.device newCommandQueue];
    context.deviceName = context.device.name;
    return (__bridge_retained void *)context;
  }
}

HT_EXPORT const char *ht_device_name(void *handle) {
  return ((__bridge HTContext *)handle).deviceName.UTF8String;
}

HT_EXPORT void ht_destroy(void *handle) {
  if (handle) CFRelease(handle);
}

// `params` is the kernel's Params struct as 32-bit words; word 2 is the index
// of the first photon and is advanced for each batch. `out` must hold
// photons * HT_STRIDE floats. Returns 0 on success.
HT_EXPORT int ht_run(void *handle, const uint32_t *params, int words,
                     uint32_t photons, float *out, uint32_t *outCount) {
  HTContext *context = (__bridge HTContext *)handle;
  *outCount = 0;
  uint32_t batch = photons < HT_BATCH ? photons : HT_BATCH;
  if (batch == 0) return 0;

  id<MTLBuffer> records = [context.device
      newBufferWithLength:(NSUInteger)batch * HT_STRIDE * sizeof(float)
                  options:MTLResourceStorageModeShared];
  id<MTLBuffer> counter =
      [context.device newBufferWithLength:sizeof(uint32_t)
                                  options:MTLResourceStorageModeShared];
  uint32_t local[64];
  if (!records || !counter || words > 64) return 1;
  memcpy(local, params, (size_t)words * sizeof(uint32_t));
  const uint32_t first = local[2];

  for (uint32_t done = 0; done < photons; done += batch) {
    @autoreleasepool {
      uint32_t count = photons - done < batch ? photons - done : batch;
      local[2] = first + done;
      memset(counter.contents, 0, sizeof(uint32_t));
      id<MTLCommandBuffer> commands = [context.queue commandBuffer];
      id<MTLComputeCommandEncoder> encoder = [commands computeCommandEncoder];
      [encoder setComputePipelineState:context.pipeline];
      [encoder setBytes:local length:(NSUInteger)words * 4 atIndex:0];
      [encoder setBuffer:records offset:0 atIndex:1];
      [encoder setBuffer:counter offset:0 atIndex:2];
      NSUInteger width = context.pipeline.maxTotalThreadsPerThreadgroup;
      [encoder dispatchThreads:MTLSizeMake(count, 1, 1)
          threadsPerThreadgroup:MTLSizeMake(width, 1, 1)];
      [encoder endEncoding];
      [commands commit];
      [commands waitUntilCompleted];
      if (commands.status != MTLCommandBufferStatusCompleted) return 2;

      uint32_t found = *(uint32_t *)counter.contents;
      memcpy(out + (size_t)*outCount * HT_STRIDE, records.contents,
             (size_t)found * HT_STRIDE * sizeof(float));
      *outCount += found;
    }
  }
  return 0;
}
