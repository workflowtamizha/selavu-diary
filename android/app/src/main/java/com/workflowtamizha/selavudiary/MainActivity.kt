package com.workflowtamizha.selavudiary

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.InputType
import android.view.ViewGroup
import android.widget.*
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.*

// Selavu Diary for Android — original free money diary. Own name, design and code.
// No login, no payments, no network, no tracking. Data stays on device.

data class Tx(val title: String, val amount: Double, val income: Boolean,
              val category: String, val account: String, val time: Long)

class MainActivity : Activity() {
    private val items = mutableListOf<Tx>()
    private lateinit var summary: TextView
    private lateinit var listBox: LinearLayout
    private lateinit var titleInput: EditText
    private lateinit var amountInput: EditText
    private lateinit var categorySpinner: Spinner
    private lateinit var accountSpinner: Spinner
    private val categories = listOf("Food", "Groceries", "Travel", "Bills", "Shopping",
        "Health", "Education", "Entertainment", "Rent", "Salary", "Business", "Freelance", "Other")
    private val accounts = listOf("Cash", "UPI", "Bank", "Card", "Wallet")
    private val monthlyBudget = 30000.0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        load()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(48, 64, 48, 48)
            background = GradientDrawable(GradientDrawable.Orientation.TL_BR, intArrayOf(Color.rgb(0,150,150), Color.rgb(0,110,180), Color.rgb(110,70,200)))
        }
        val scroll = ScrollView(this)
        scroll.addView(root)
        setContentView(scroll)

        root.addView(TextView(this).apply {
            text = "Selavu Diary"
            textSize = 30f
            setTextColor(Color.WHITE)
        })
        root.addView(TextView(this).apply {
            text = "Free money diary • No login • No payments"
            textSize = 14f
            setTextColor(Color.GRAY)
        })
        summary = TextView(this).apply { textSize = 17f; setPadding(0, 32, 0, 16) }
        root.addView(summary)

        titleInput = EditText(this).apply { hint = "Title (e.g. Groceries)" }
        amountInput = EditText(this).apply {
            hint = "Amount ₹"
            inputType = InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL
        }
        categorySpinner = Spinner(this)
        categorySpinner.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, categories)
        accountSpinner = Spinner(this)
        accountSpinner.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, accounts)
        root.addView(titleInput)
        root.addView(amountInput)
        root.addView(categorySpinner)
        root.addView(accountSpinner)

        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        row.addView(Button(this).apply {
            text = "Add Expense"
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
            setOnClickListener { addTx(false) }
        })
        row.addView(Button(this).apply {
            text = "Add Income"
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
            setOnClickListener { addTx(true) }
        })
        root.addView(row)

        root.addView(Button(this).apply {
            text = "Export CSV (Share)"
            setOnClickListener { exportCsv() }
        })
        root.addView(Button(this).apply {
            text = "Delete All Entries"
            setOnClickListener {
                items.clear(); save(); render()
                Toast.makeText(this@MainActivity, "All entries deleted", Toast.LENGTH_SHORT).show()
            }
        })

        root.addView(TextView(this).apply {
            text = "History (long-press an entry to delete)"
            textSize = 18f
            setPadding(0, 32, 0, 8)
        })
        listBox = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        root.addView(listBox)
        render()
    }

    private fun addTx(income: Boolean) {
        val title = titleInput.text.toString().trim()
        val amount = amountInput.text.toString().toDoubleOrNull() ?: 0.0
        if (title.isEmpty() || amount <= 0) {
            Toast.makeText(this, "Title and amount podunga", Toast.LENGTH_SHORT).show()
            return
        }
        items.add(0, Tx(title, amount, income,
            categorySpinner.selectedItem.toString(),
            accountSpinner.selectedItem.toString(),
            System.currentTimeMillis()))
        titleInput.text.clear(); amountInput.text.clear()
        save(); render()
    }

    private fun render() {
        val cal = Calendar.getInstance()
        val month = cal.get(Calendar.MONTH); val year = cal.get(Calendar.YEAR)
        fun inMonth(t: Tx): Boolean {
            val c = Calendar.getInstance(); c.timeInMillis = t.time
            return c.get(Calendar.MONTH) == month && c.get(Calendar.YEAR) == year
        }
        val balance = items.sumOf { if (it.income) it.amount else -it.amount }
        val inc = items.filter { it.income && inMonth(it) }.sumOf { it.amount }
        val exp = items.filter { !it.income && inMonth(it) }.sumOf { it.amount }
        val left = monthlyBudget - exp
        val byCategory = items.filter { !it.income && inMonth(it) }
            .groupBy { it.category }
            .mapValues { e -> e.value.sumOf { it.amount } }
            .entries.sortedByDescending { it.value }
            .joinToString("\n") { "  ${it.key}: ₹${fmt(it.value)}" }
        val byAccount = accounts.joinToString("\n") { name ->
            val total = items.filter { it.account == name }
                .sumOf { if (it.income) it.amount else -it.amount }
            "  $name: ₹${fmt(total)}"
        }
        summary.text = "Balance: ₹${fmt(balance)}\n" +
            "This month — Income ₹${fmt(inc)} • Expense ₹${fmt(exp)}\n" +
            "Saved this month: ₹${fmt(inc - exp)}\n" +
            "Budget ₹${fmt(monthlyBudget)} — ${if (left >= 0) "₹${fmt(left)} left" else "₹${fmt(-left)} over!"}\n\n" +
            "Top categories:\n${if (byCategory.isEmpty()) "  —" else byCategory}\n\n" +
            "Accounts:\n$byAccount"

        listBox.removeAllViews()
        val dateFmt = SimpleDateFormat("dd MMM yyyy", Locale.ENGLISH)
        if (items.isEmpty()) {
            listBox.addView(TextView(this).apply { text = "No entries yet. Add your first one above." })
        }
        for (tx in items) {
            val tv = TextView(this).apply {
                text = "${if (tx.income) "+" else "−"}₹${fmt(tx.amount)}  ${tx.title}\n" +
                    "${tx.category} • ${tx.account} • ${dateFmt.format(Date(tx.time))}"
                textSize = 16f
                setPadding(0, 14, 0, 14)
                setTextColor(if (tx.income) Color.rgb(20, 130, 60) else Color.DKGRAY)
            }
            tv.setOnLongClickListener {
                items.remove(tx); save(); render()
                Toast.makeText(this, "Deleted: ${tx.title}", Toast.LENGTH_SHORT).show()
                true
            }
            listBox.addView(tv)
        }
    }

    private fun fmt(v: Double): String =
        if (v % 1.0 == 0.0) String.format(Locale.ENGLISH, "%,.0f", v)
        else String.format(Locale.ENGLISH, "%,.2f", v)

    private fun exportCsv() {
        val dateFmt = SimpleDateFormat("yyyy-MM-dd", Locale.ENGLISH)
        val sb = StringBuilder("Date,Title,Type,Category,Account,Amount\n")
        for (tx in items) {
            sb.append("${dateFmt.format(Date(tx.time))},${tx.title.replace(",", " ")}," +
                "${if (tx.income) "Income" else "Expense"},${tx.category},${tx.account},${tx.amount}\n")
        }
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_SUBJECT, "Selavu Diary CSV")
            putExtra(Intent.EXTRA_TEXT, sb.toString())
        }
        startActivity(Intent.createChooser(intent, "Export CSV"))
    }

    private fun save() {
        val arr = JSONArray()
        for (tx in items) {
            arr.put(JSONObject().apply {
                put("title", tx.title); put("amount", tx.amount); put("income", tx.income)
                put("category", tx.category); put("account", tx.account); put("time", tx.time)
            })
        }
        getSharedPreferences("selavu", MODE_PRIVATE).edit().putString("tx", arr.toString()).apply()
    }

    private fun load() {
        val raw = getSharedPreferences("selavu", MODE_PRIVATE).getString("tx", null)
        if (raw == null) {
            val now = System.currentTimeMillis(); val day = 86400000L
            items.addAll(listOf(
                Tx("Lunch", 220.0, false, "Food", "UPI", now),
                Tx("Groceries", 1250.0, false, "Groceries", "UPI", now - day),
                Tx("Electricity bill", 840.0, false, "Bills", "UPI", now - 3 * day),
                Tx("Freelance work", 6000.0, true, "Freelance", "Bank", now - 5 * day),
                Tx("Monthly salary", 45000.0, true, "Salary", "Bank", now - 10 * day)
            ))
            save()
            return
        }
        val arr = JSONArray(raw)
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            items.add(Tx(o.getString("title"), o.getDouble("amount"), o.getBoolean("income"),
                o.getString("category"), o.getString("account"), o.getLong("time")))
        }
    }
}
