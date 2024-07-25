@inline function _check_kernel_size(kernelHeight, kernelWidth)
    (kernelWidth % 2 != 0 && kernelHeight % 2 != 0) ||
        throw(ArgumentError(lazy"kernel width ($(kernelWidth)) and kernel height ($(kernelHeight)) must both be odd numbers."))
    return
end
@inline function _check_kernel_diameter(kernelDiameter)
    (kernelDiameter % 2 != 0) ||
        throw(ArgumentError(lazy"kernelDiameter ($(kernelDiameter)) must be an odd value."))
    return
end

## morphological image filters

# The following two filter definitions are defined with the MPSImageBox-like filters
# @objcwrapper immutable=false MPSImageAreaMax <: MPSUnaryImageKernel
# @objcwrapper immutable=false MPSImageAreaMin <: MPSImageAreaMax

# @objcwrapper immutable=false MPSImageDilate <: MPSUnaryImageKernel
# @objcwrapper immutable=false MPSImageErode <: MPSImageDilate

for filt in (:MPSImageDilate, :MPSImageErode)
    @eval begin
        export $filt

        $(filt)(dev::MTLDevice, kernelWidth::Integer, kernelHeight::Integer, values::AbstractMatrix{Float32}) =
            $(filt)(dev, kernelWidth, kernelHeight, view(values,:))
        function $(filt)(dev::MTLDevice, kernelWidth::Integer, kernelHeight::Integer, values::AbstractVector{Float32})
            _check_kernel_size(kernelHeight, kernelWidth)
            kernel = @objc [$filt alloc]::id{$filt}
            obj = $(filt)(kernel)
            finalizer(release, obj)
            @objc [obj::id{$filt} initWithDevice:dev::id{MTLDevice}
                                        kernelWidth:kernelWidth::Int
                                        kernelHeight:kernelHeight::Int
                                        values:values::Vector{Float32}]::id{$filt}
            return obj
        end
    end
end

## convolution image filters

export MPSImageConvolution

# @objcwrapper immutable=false MPSImageConvolution <: MPSUnaryImageKernel

MPSImageConvolution(dev::MTLDevice, kernelWidth::Integer, kernelHeight::Integer, weights::AbstractMatrix{Float32}) =
    MPSImageConvolution(dev, kernelWidth, kernelHeight, view(weights,:))
function MPSImageConvolution(dev::MTLDevice, kernelWidth::Integer, kernelHeight::Integer, weights::AbstractVector{Float32})
    _check_kernel_size(kernelHeight, kernelWidth)
    kernel = @objc [MPSImageConvolution alloc]::id{MPSImageConvolution}
    obj = MPSImageConvolution(kernel)
    finalizer(release, obj)
    @objc [obj::id{MPSImageConvolution} initWithDevice:dev::id{MTLDevice}
                                kernelWidth:kernelWidth::Int
                                kernelHeight:kernelHeight::Int
                                weights:weights::Vector{Float32}]::id{MPSImageConvolution}
    return obj
end

export MPSImageMedian

# @objcwrapper immutable=false MPSImageMedian <: MPSUnaryImageKernel

function MPSImageMedian(dev::MTLDevice, kernelDiameter::Integer)
    _check_kernel_diameter(kernelDiameter)
    kernel = @objc [MPSImageMedian alloc]::id{MPSImageMedian}
    obj = MPSImageMedian(kernel)
    finalizer(release, obj)
    @objc [obj::id{MPSImageMedian} initWithDevice:dev::id{MTLDevice}
                                kernelDiameter:kernelDiameter::Int]::id{MPSImageMedian}
    return obj
end
maxKernelDiameter() = @objc [MPSImageMedian maxKernelDiameter]::Int
minKernelDiameter() = @objc [MPSImageMedian minKernelDiameter]::Int


# @objcwrapper immutable=false MPSImageBox <: MPSUnaryImageKernel
# @objcwrapper immutable=false MPSImageTent <: MPSImageBox
for filt in (:MPSImageBox, :MPSImageTent, :MPSImageAreaMin, :MPSImageAreaMax)
    @eval begin
        export $filt

        function $(filt)(dev::MTLDevice, kernelWidth::Integer, kernelHeight::Integer)
            _check_kernel_size(kernelHeight, kernelWidth)
            kernel = @objc [$filt alloc]::id{$filt}
            obj = $(filt)(kernel)
            finalizer(release, obj)
            @objc [obj::id{$filt} initWithDevice:dev::id{MTLDevice}
                                        kernelWidth:kernelWidth::Int
                                        kernelHeight:kernelHeight::Int]::id{$filt}
            return obj
        end
    end
end

export MPSImageGaussianBlur

# @objcwrapper immutable=false MPSImageGaussianBlur <: MPSUnaryImageKernel

function MPSImageGaussianBlur(dev::MTLDevice, sigma::Real)
    kernel = @objc [MPSImageGaussianBlur alloc]::id{MPSImageGaussianBlur}
    obj = MPSImageGaussianBlur(kernel)
    finalizer(release, obj)
    @objc [obj::id{MPSImageGaussianBlur} initWithDevice:dev::id{MTLDevice}
                                  sigma:sigma::Float32]::id{MPSImageGaussianBlur}
    return obj
end

@objcwrapper immutable=false MPSImageSobel <: MPSUnaryImageKernel
# TODO: How to convert property to array?
# @objcproperties MPSImageSobel begin
#     @autoproperty colorTransform::Vector{Float32}
# end

function MPSImageSobel(dev::MTLDevice, transform=DEFAULT_TRANSFORM)
    kernel = @objc [MPSImageSobel alloc]::id{MPSImageSobel}
    obj = MPSImageSobel(kernel)
    finalizer(release, obj)
    @objc [obj::id{MPSImageSobel} initWithDevice:dev::id{MTLDevice}
                                      linearGrayColorTransform:transform::Vector{Float32}]::id{MPSImageSobel}
    return obj
end

# TODO: MPSImagePyramid, MPSImageLaplacian, MPSImageGaussianPyramid, MPSImageLaplacianPyramid, MPSImageLaplacianPyramidAdd, MPSImageLaplacianPyramidSubtract


## histogram image filters

# TODO: MPSImageHistogram, MPSImageHistogramEqualization, MPSImageHistogramSpecification


## image threshold filters

@objcwrapper immutable=false MPSImageThresholdBinary <: MPSUnaryImageKernel
@objcwrapper immutable=false MPSImageThresholdBinaryInverse <: MPSUnaryImageKernel
@objcwrapper immutable=false MPSImageThresholdToZero <: MPSUnaryImageKernel
@objcwrapper immutable=false MPSImageThresholdToZeroInverse <: MPSUnaryImageKernel
@objcwrapper immutable=false MPSImageThresholdTruncate <: MPSUnaryImageKernel

@objcproperties MPSImageThresholdBinary begin
    @autoproperty thresholdValue::Float32
    @autoproperty maximumValue::Float32
    # @autoproperty transform::Float32
end
@objcproperties MPSImageThresholdBinaryInverse begin
    @autoproperty thresholdValue::Float32
    @autoproperty maximumValue::Float32
    # @autoproperty transform::Float32
end
@objcproperties MPSImageThresholdToZero begin
    @autoproperty thresholdValue::Float32
    # @autoproperty transform::Float32
end
@objcproperties MPSImageThresholdToZeroInverse begin
    @autoproperty thresholdValue::Float32
    # @autoproperty transform::Float32
end
@objcproperties MPSImageThresholdTruncate begin
    @autoproperty thresholdValue::Float32
    # @autoproperty transform::Float32
end

for filt in (:MPSImageThresholdBinary, :MPSImageThresholdBinaryInverse)
    @eval begin
        function $(filt)(dev::MTLDevice, thresholdValue::Float32, maximumValue::Float32, transform=DEFAULT_TRANSFORM)
            kernel = @objc [$filt alloc]::id{$filt}
            obj = $(filt)(kernel)
            finalizer(release, obj)
            @objc [obj::id{$filt} initWithDevice:dev::id{MTLDevice}
                                        thresholdValue:thresholdValue::Float32
                                        maximumValue:maximumValue::Float32
                                        linearGrayColorTransform:transform::Vector{Float32}]::id{$filt}
            return obj
        end
    end
end
for filt in (:MPSImageThresholdToZero, :MPSImageThresholdToZeroInverse, :MPSImageThresholdTruncate)
    @eval begin
        function $(filt)(dev::MTLDevice, thresholdValue::Float32, transform=DEFAULT_TRANSFORM)
            kernel = @objc [$filt alloc]::id{$filt}
            obj = $(filt)(kernel)
            finalizer(release, obj)
            @objc [obj::id{$filt} initWithDevice:dev::id{MTLDevice}
                                        thresholdValue:thresholdValue::Float32
                                        linearGrayColorTransform:transform::Vector{Float32}]::id{$filt}
            return obj
        end
    end
end



## image integral filters #

# TODO: MPSImageIntegral, MPSImageIntegralOfSquares


# image manipulation filters #

mutable struct MPSScaleTransform
    scaleX::Float64
    scaleY::Float64
    translateX::Float64
    translateY::Float64

    MPSScaleTransform(scaleX=0.0, scaleY=0.0, translateX=0.0, translateY=0.0) = new(Float64(scaleX), Float64(scaleY), Float64(translateX), Float64(translateY))
 end
 Base.unsafe_convert(::Type{<:Ptr}, st::MPSScaleTransform) = pointer_from_objref(st)
 unsafe_pointer_to_objref

@objcwrapper immutable=false MPSImageScale <: MPSUnaryImageKernel

@objcproperties MPSImageScale begin
    @autoproperty scaleTransform::Ptr{Nothing} type=Ptr{MPSScaleTransform} setter=setScaleTransform
end

@objcwrapper immutable=false MPSImageLanczosScale <: MPSImageScale
@objcwrapper immutable=false MPSImageBilinearScale <: MPSImageScale

for filt in (:MPSImageLanczosScale, :MPSImageBilinearScale)
    @eval begin
        export $filt

        function $(filt)(dev::MTLDevice)
            kernel = @objc [$filt alloc]::id{$filt}
            obj = $(filt)(kernel)
            finalizer(release, obj)
            @objc [obj::id{$filt} initWithDevice:dev::id{MTLDevice}]::id{$filt}
            return obj
        end
    end
end


## image statistics filters

# TODO: MPSImageSatisticsMean, MPSImageSatisticsMeanAndVariance, MPSImageSatisticsMinAndMax


## image reduction filters #

# @objcwrapper immutable=false MPSImageReduceUnary <: MPSUnaryImageKernel

# Implement the MPSImageReduce kernels
for dim in (:Row, :Column), func in (:Max, :Min, :Sum, :Mean)
    fullfunc = Symbol(:MPSImageReduce, dim, func)
    @eval begin
        export $fullfunc
    end
    @eval begin
        function $fullfunc(dev)
            kernel = @objc [$fullfunc alloc]::id{$fullfunc}
            obj = $fullfunc(kernel)
            finalizer(release, obj)
            @objc [obj::id{$fullfunc} initWithDevice:dev::id{MTLDevice}]::id{$fullfunc}
            return obj
        end
    end
end


## image arithmetic filters

# @objcwrapper immutable=false MPSImageArithmetic <: MPSBinaryImageKernel

# Implement the MPSImageArithmetic kernels
for func in (:Add, :Subtract, :Multiply, :Divide)
    fullfunc = Symbol(:MPSImage, func)
    @eval begin
        export $fullfunc
    end
    @eval begin
        function $fullfunc(dev)
            kernel = @objc [$fullfunc alloc]::id{$fullfunc}
            obj = $fullfunc(kernel)
            finalizer(release, obj)
            @objc [obj::id{$fullfunc} initWithDevice:dev::id{MTLDevice}]::id{$fullfunc}
            return obj
        end
    end
end


## high-level blurring functionality

function unaryfilter(kernel, image; pixelFormat=MTL.MTLPixelFormatRGBA8Unorm, async=false)
    res = copy(image)

    w,h = size(image)

    alignment = MTL.minimumLinearTextureAlignmentForPixelFormat(device(), pixelFormat)
    preBytesPerRow = sizeof(eltype(image))*w

    rowoffset = alignment - (preBytesPerRow - 1) % alignment - 1
    bytesPerRow = preBytesPerRow + rowoffset

    textDesc1 = MTLTextureDescriptor(pixelFormat, w, h)
    textDesc1.usage = MTL.MTLTextureUsageShaderRead | MTL.MTLTextureUsageShaderWrite
    text1 = MTL.MTLTexture(image.data.rc.obj, textDesc1, 0, bytesPerRow)

    textDesc2 = MTLTextureDescriptor(pixelFormat, w, h)
    textDesc2.usage = MTL.MTLTextureUsageShaderRead | MTL.MTLTextureUsageShaderWrite
    text2 = MTL.MTLTexture(res.data.rc.obj, textDesc2, 0, bytesPerRow)

    cmdbuf = MTLCommandBuffer(global_queue(device()))
    encode!(cmdbuf, kernel, text1, text2)
    commit!(cmdbuf)

    async || wait_completed(cmdbuf)

    return res
end

function binaryfilter(kernel, image1, image2; pixelFormat=MTL.MTLPixelFormatRGBA8Unorm, async=false)
    res = copy(image1)

    w,h = size(image1)

    alignment = MTL.minimumLinearTextureAlignmentForPixelFormat(current_device(), pixelFormat)
    preBytesPerRow = sizeof(eltype(image1))*w

    rowoffset = alignment - (preBytesPerRow - 1) % alignment - 1
    bytesPerRow = preBytesPerRow + rowoffset

    textDesc1 = MTLTextureDescriptor(pixelFormat, w, h)
    textDesc1.usage = MTL.MTLTextureUsageShaderRead | MTL.MTLTextureUsageShaderWrite
    text1 = MTL.MTLTexture(image1.data.rc.obj, textDesc1, 0, bytesPerRow)

    textDesc2 = MTLTextureDescriptor(pixelFormat, w, h)
    textDesc2.usage = MTL.MTLTextureUsageShaderRead | MTL.MTLTextureUsageShaderWrite
    text2 = MTL.MTLTexture(image2.data.rc.obj, textDesc2, 0, bytesPerRow)

    textDesc3 = MTLTextureDescriptor(pixelFormat, w, h)
    textDesc3.usage = MTL.MTLTextureUsageShaderRead | MTL.MTLTextureUsageShaderWrite
    text3 = MTL.MTLTexture(res.data.rc.obj, textDesc3, 0, bytesPerRow)

    cmdbuf = MTLCommandBuffer(global_queue(current_device()))
    encode!(cmdbuf, kernel, text1, text2, text3)
    commit!(cmdbuf)

    async || wait_completed(cmdbuf)

    return res
end

function gaussianblur(image; sigma, kwargs...)
    kernel = MPSImageGaussianBlur(device(), sigma)
    return unaryfilter(kernel, image; kwargs...)
end

function boxblur(image, kernelWidth, kernelHeight; kwargs...)
    kernel = MPSImageBox(device(), kernelWidth, kernelHeight)
    return unaryfilter(kernel, image; kwargs...)
end
