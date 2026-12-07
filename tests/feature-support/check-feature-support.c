#define COBJMACROS
#define INITGUID
#include <windows.h>
#include <stdio.h>
#include <d3d11.h>
#include <d3d12.h>
#include <dxgi1_4.h>

static const char *level_name(D3D_FEATURE_LEVEL level)
{
    switch (level)
    {
    case D3D_FEATURE_LEVEL_9_1: return "9_1";
    case D3D_FEATURE_LEVEL_9_2: return "9_2";
    case D3D_FEATURE_LEVEL_9_3: return "9_3";
    case D3D_FEATURE_LEVEL_10_0: return "10_0";
    case D3D_FEATURE_LEVEL_10_1: return "10_1";
    case D3D_FEATURE_LEVEL_11_0: return "11_0";
    case D3D_FEATURE_LEVEL_11_1: return "11_1";
    case D3D_FEATURE_LEVEL_12_0: return "12_0";
    case D3D_FEATURE_LEVEL_12_1: return "12_1";
    case D3D_FEATURE_LEVEL_12_2: return "12_2";
    default: return "unknown";
    }
}

static void print_adapter(void)
{
    IDXGIFactory1 *factory;
    IDXGIAdapter1 *adapter;
    DXGI_ADAPTER_DESC1 desc;
    HRESULT hr = CreateDXGIFactory1(&IID_IDXGIFactory1, (void **)&factory);

    if (FAILED(hr))
    {
        printf("  \"dxgi\": {\"error\": \"0x%08lx\"},\n", hr);
        return;
    }
    if (SUCCEEDED(IDXGIFactory1_EnumAdapters1(factory, 0, &adapter)))
    {
        IDXGIAdapter1_GetDesc1(adapter, &desc);
        printf("  \"dxgi\": {\"adapter\": \"%ls\", \"vendor\": \"0x%04x\", \"device\": \"0x%04x\", \"video_memory_mb\": %llu},\n",
               desc.Description, desc.VendorId, desc.DeviceId,
               (unsigned long long)desc.DedicatedVideoMemory / (1024 * 1024));
        IDXGIAdapter1_Release(adapter);
    }
    IDXGIFactory1_Release(factory);
}

static void print_d3d11(void)
{
    static const D3D_FEATURE_LEVEL levels[] =
    {
        D3D_FEATURE_LEVEL_11_1, D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_1, D3D_FEATURE_LEVEL_10_0,
    };
    D3D_FEATURE_LEVEL level;
    ID3D11Device *device;
    HRESULT hr = D3D11CreateDevice(NULL, D3D_DRIVER_TYPE_HARDWARE, NULL, 0, levels, (UINT)(sizeof(levels) / sizeof(levels[0])),
                                   D3D11_SDK_VERSION, &device, &level, NULL);

    if (FAILED(hr))
    {
        printf("  \"d3d11\": {\"error\": \"0x%08lx\"},\n", hr);
        return;
    }
    printf("  \"d3d11\": {\"feature_level\": \"%s\"},\n", level_name(level));
    ID3D11Device_Release(device);
}

static void print_d3d12(void)
{
    static const D3D_FEATURE_LEVEL requested[] =
    {
        D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_11_1, D3D_FEATURE_LEVEL_12_0,
        D3D_FEATURE_LEVEL_12_1, D3D_FEATURE_LEVEL_12_2,
    };
    D3D12_FEATURE_DATA_FEATURE_LEVELS levels = {(UINT)(sizeof(requested) / sizeof(requested[0])), requested, D3D_FEATURE_LEVEL_11_0};
    D3D12_FEATURE_DATA_SHADER_MODEL model = {D3D_SHADER_MODEL_6_7};
    D3D12_FEATURE_DATA_D3D12_OPTIONS options = {0};
    D3D12_FEATURE_DATA_D3D12_OPTIONS5 options5 = {0};
    D3D12_FEATURE_DATA_D3D12_OPTIONS7 options7 = {0};
    ID3D12Device *device;
    HRESULT hr = D3D12CreateDevice(NULL, D3D_FEATURE_LEVEL_11_0, &IID_ID3D12Device, (void **)&device);

    if (FAILED(hr))
    {
        printf("  \"d3d12\": {\"error\": \"0x%08lx\"}\n", hr);
        return;
    }
    printf("  \"d3d12\": {");
    if (SUCCEEDED(ID3D12Device_CheckFeatureSupport(device, D3D12_FEATURE_FEATURE_LEVELS, &levels, sizeof(levels))))
        printf("\"max_feature_level\": \"%s\", ", level_name(levels.MaxSupportedFeatureLevel));
    if (SUCCEEDED(ID3D12Device_CheckFeatureSupport(device, D3D12_FEATURE_SHADER_MODEL, &model, sizeof(model))))
        printf("\"shader_model\": \"%d.%d\", ", model.HighestShaderModel >> 4, model.HighestShaderModel & 0xf);
    if (SUCCEEDED(ID3D12Device_CheckFeatureSupport(device, D3D12_FEATURE_D3D12_OPTIONS, &options, sizeof(options))))
        printf("\"tiled_resources_tier\": %d, \"resource_binding_tier\": %d, \"conservative_rasterization_tier\": %d, ",
               options.TiledResourcesTier, options.ResourceBindingTier, options.ConservativeRasterizationTier);
    if (SUCCEEDED(ID3D12Device_CheckFeatureSupport(device, D3D12_FEATURE_D3D12_OPTIONS5, &options5, sizeof(options5))))
        printf("\"raytracing_tier\": %d, ", options5.RaytracingTier);
    if (SUCCEEDED(ID3D12Device_CheckFeatureSupport(device, D3D12_FEATURE_D3D12_OPTIONS7, &options7, sizeof(options7))))
        printf("\"mesh_shader_tier\": %d", options7.MeshShaderTier);
    else
        printf("\"mesh_shader_tier\": null");
    printf("}\n");
    ID3D12Device_Release(device);
}

int main(void)
{
    printf("{\n");
    print_adapter();
    print_d3d11();
    print_d3d12();
    printf("}\n");
    return 0;
}
