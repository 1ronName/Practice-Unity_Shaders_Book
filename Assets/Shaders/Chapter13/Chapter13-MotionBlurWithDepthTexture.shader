Shader "Unity Shaders Book/Chapter 13/Motion Blur With Depth Texture"
{
    Properties
    {
        _MainTex ("Base (RGB)", 2D) = "white" {}
        _BlurSize ("Blur Size", Float) = 1.0
    }
    SubShader
    {
        CGINCLUDE
        sampler2D _MainTex;
        half4 _MainTex_TexelSize;
        sampler2D _CameraDepthTexture;
        float4x4 _CurrentViewProjectionInverseMatrix;
        float4x4 _PreviousViewProjectionMatrix;
        half _BlurSize;

        struct appdata_img {
            float4 vertex : POSITION;
            float2 texcoord : TEXCOORD0;
        };

        struct v2f {
            float4 pos : SV_POSITION;
            half2 uv : TEXCOORD0;
            half2 uv_depth : TEXCOORD1;
        };

        v2f vert (appdata_img v) {
            v2f o;
            o.pos = UnityObjectToClipPos(v.vertex);

            o.uv = v.texcoord;
            o.uv_depth = v.texcoord;

            #if UNITY_UV_STARTS_AT_TOP
            if (_MainTex_TexelSize.y < 0)
                o.uv_depth.y = 1- o.uv_depth.y;
            #endif

            return o;
        }

        fixed4 frag (v2f i) : SV_Target {
            // 获取此像素的深度纹理值
            float d = SAMPLE_DEPTH_TEXTURE(_CameraDepthTexture, i.uv_depth);
            // H 是像素的NDC坐标
            float4 H = float4(i.uv.x * 2 - 1, i.uv.y*2 - 1, d * 2 -1, 1);
            // 使用 视角-投影逆矩阵 变换
            float4 D = mul(_CurrentViewProjectionInverseMatrix, H);
            // 除以 w 来获得世界位置
            float4 worldPos = D / D.w;

            // 当前视角空间位置
            float4 currentPos = H;
            // 使用之前的视角-投影矩阵变换 世界坐标
            float4 previousPos = mul(_PreviousViewProjectionMatrix, worldPos);
            // 通过除以 w，转化到 [-1, 1] 齐次空间
            previousPos /= previousPos.w;

            // 使用本帧位置和上一帧位置来计算像素速度
            float2 velocity = (currentPos.xy - previousPos.xy)/2.0f;

            float2 uv = i.uv;
            float4 c =tex2D(_MainTex, uv);
            uv += velocity * _BlurSize;
            for(int it = 1; it < 3; it++, uv+=velocity * _BlurSize) {
                float4 currentColor = tex2D(_MainTex, uv);
                c += currentColor;
            }
            c /= 3;

            return fixed4(c.rgb, 1.0);
        }
        
        ENDCG

        ZTest Always Cull Off ZWrite Off

        Pass
        {
            CGPROGRAM

            #pragma vertex vert
            #pragma fragment frag

            ENDCG
        }

    }
    Fallback Off
}
