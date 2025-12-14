Shader "Fractal/Fractal URP GPU"
{
    Properties
    {
        _BaseColor ("Base Color", Color) = (1,1,1,1)
        _Smoothness ("Smoothness", Range(0,1)) = 0.5
    }

    SubShader
    {
        Tags
        {
            "RenderPipeline"="UniversalPipeline"
            "RenderType"="Opaque"
            "Queue"="Geometry"
        }

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma target 4.5
            #pragma vertex vert
            #pragma fragment frag

            #pragma multi_compile_instancing
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS
            #pragma multi_compile _ _ADDITIONAL_LIGHTS

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            StructuredBuffer<float3x4> _Matrices;

            float4 _BaseColor;
            float _Smoothness;

            struct Attributes
            {
                float3 positionOS : POSITION;
                float3 normalOS   : NORMAL;
                uint instanceID   : SV_InstanceID;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float3 normalWS   : TEXCOORD0;
            };

            Varyings vert (Attributes IN)
            {
               Varyings OUT;

                  float3x4 m = _Matrices[IN.instanceID];

                  // Object → World
                  float3 positionWS =
                      m._m00_m01_m02 * IN.positionOS.x +
                      m._m10_m11_m12 * IN.positionOS.y +
                      m._m20_m21_m22 * IN.positionOS.z +
                      float3(m._m03, m._m13, m._m23);

                  // Normal → World (no translation)
                  float3 normalWS =
                      normalize(
                          m._m00_m01_m02 * IN.normalOS.x +
                          m._m10_m11_m12 * IN.normalOS.y +
                          m._m20_m21_m22 * IN.normalOS.z
                      );

                  OUT.positionCS = TransformWorldToHClip(positionWS);
                  OUT.normalWS = normalWS;

                  return OUT;
            }

            half4 frag (Varyings IN) : SV_Target
            {
                Light light = GetMainLight();
                float NdotL = saturate(dot(IN.normalWS, light.direction));

                float3 color = _BaseColor.rgb * (0.2 + NdotL);
                return float4(color, 1.0);
            }

            ENDHLSL
        }
    }
}
