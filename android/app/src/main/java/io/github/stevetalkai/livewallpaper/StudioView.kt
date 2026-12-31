package io.github.stevetalkai.livewallpaper

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.widget.*

class StudioView(context: Context) : ScrollView(context) {
    private val night = Color.rgb(11,17,32)
    private val light = Color.rgb(185,198,219)
    private val mint = Color.rgb(113,231,207)
    private val surface = Color.rgb(32,45,69)
    private val column = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
    private val title = label(R.string.app_name,23,true)
    private val tagline = label(R.string.tagline,14)
    val name = label(R.string.sample,18,true)
    val status = label(R.string.preview,13)
    val scene = FrameLayout(context).apply {
        background = fill(Color.rgb(9,25,57),18)
        clipToOutline = true
    }
    val choose = button(R.string.choose)
    val apply = button(R.string.apply, true)
    val sample = button(R.string.sample_button)
    val previous = button(R.string.previous)
    val prompt = button(R.string.prompt).apply { setTextColor(mint) }

    init {
        isFillViewport = true
        setBackgroundColor(night)
        addView(column,LayoutParams(-1,-2))
        column.setPadding(dp(18),dp(18),dp(18),dp(20))
        column.addView(title,params())
        column.addView(tagline,params(4))
        column.addView(scene,params(16).apply { height = dp(290) })
        name.maxLines = 1
        name.ellipsize = TextUtils.TruncateAt.MIDDLE
        column.addView(name,params(14))
        status.maxLines = 2
        status.ellipsize = TextUtils.TruncateAt.END
        column.addView(status,params(4))
        column.addView(row(choose,apply),params(14))
        column.addView(row(sample,previous),params(8))
        column.addView(prompt,params(8))
        column.addView(label(R.string.privacy,12),params(12))
        setOnApplyWindowInsetsListener { _,insets ->
            if (android.os.Build.VERSION.SDK_INT >= 30) {
                val bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
                setPadding(bars.left,bars.top,bars.right,bars.bottom)
            } else {
                @Suppress("DEPRECATION")
                setPadding(insets.systemWindowInsetLeft,insets.systemWindowInsetTop,
                    insets.systemWindowInsetRight,insets.systemWindowInsetBottom)
            }
            insets
        }
    }

    override fun onMeasure(widthMeasureSpec:Int, heightMeasureSpec:Int) {
        val available = MeasureSpec.getSize(heightMeasureSpec)-paddingTop-paddingBottom
        val width = MeasureSpec.getSize(widthMeasureSpec) - paddingLeft - paddingRight - dp(36)
        scene.layoutParams.height = minOf((available*.46).toInt(),width).coerceIn(dp(174),dp(460))
        super.onMeasure(widthMeasureSpec,heightMeasureSpec)
    }

    private fun dp(size:Int) = (size*resources.displayMetrics.density+.5f).toInt()
    private fun params(top:Int=0) = LinearLayout.LayoutParams(-1,-2).apply { topMargin = dp(top) }

    private fun fill(color:Int,radius:Int) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = dp(radius).toFloat()
    }

    private fun label(id:Int,size:Int,bold:Boolean=false) = TextView(context).apply {
        setText(id); textSize = size.toFloat()
        setTextColor(if (bold) Color.WHITE else light)
        if (bold) setTypeface(typeface,Typeface.BOLD)
        includeFontPadding = false
    }

    private fun button(id:Int,primary:Boolean=false) = Button(context).apply {
        isAllCaps = false
        setText(id)
        textSize = 14f
        setPadding(dp(7),dp(9),dp(7),dp(9))
        minHeight = dp(48)
        gravity = Gravity.CENTER
        background = android.graphics.drawable.RippleDrawable(
            android.content.res.ColorStateList.valueOf(0x33777777),
            fill(if(primary) mint else surface,13),null)
        setTextColor(if (primary) night else Color.WHITE)
    }

    private fun row(left:View,right:View) = LinearLayout(context).apply {
        orientation = LinearLayout.HORIZONTAL
        addView(left,LinearLayout.LayoutParams(0,-1,1f))
        addView(right,LinearLayout.LayoutParams(0,-1,1f).apply { leftMargin=dp(8) })
    }
}
