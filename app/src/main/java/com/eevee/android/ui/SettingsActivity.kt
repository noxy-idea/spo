package com.eevee.android.ui

import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.eevee.android.R
import com.eevee.android.data.StatusItem
import com.eevee.android.data.StatusStore

class SettingsActivity : AppCompatActivity() {
    private var items: List<StatusItem> = emptyList()

    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        setContentView(R.layout.activity_settings)
        items = StatusStore.load(this)
        findViewById<RecyclerView>(R.id.list).apply {
            layoutManager = LinearLayoutManager(this@SettingsActivity)
            adapter = Adapter()
        }
    }

    override fun onResume() {
        super.onResume()
        items = StatusStore.load(this)
        (findViewById<RecyclerView>(R.id.list).adapter)?.notifyDataSetChanged()
    }

    inner class Adapter : RecyclerView.Adapter<VH>() {
        override fun onCreateViewHolder(p: ViewGroup, v: Int) =
            VH(layoutInflater.inflate(R.layout.item_status, p, false))

        override fun getItemCount() = StatusStore.labels.size

        override fun onBindViewHolder(h: VH, pos: Int) {
            val (id, label) = StatusStore.labels.entries.elementAt(pos)
            val item = items.firstOrNull { it.id == id }
            h.title.text = label
            h.detail.text = item?.detail ?: "未適用"
            h.check.setImageResource(if (item?.ok == true) R.drawable.ic_ok else R.drawable.ic_ng)
        }
    }

    class VH(v: View) : RecyclerView.ViewHolder(v) {
        val title: TextView = v.findViewById(R.id.title)
        val detail: TextView = v.findViewById(R.id.detail)
        val check: ImageView = v.findViewById(R.id.check)
    }
}
