import com.example.fitallinproj.R
import android.view.LayoutInflater
import android.view.ViewGroup
import androidx.recyclerview.widget.RecyclerView
import com.example.fitallinproj.databinding.ItemCardSchedeBinding
import com.example.fitallinproj.entity.Routine

class SchedeAdapter(
    private var items: List<Routine>,
    private val onClick: (Routine) -> Unit
) : RecyclerView.Adapter<SchedeAdapter.RoutineViewHolder>() {

    inner class RoutineViewHolder(
        private val binding: ItemCardSchedeBinding
    ) : RecyclerView.ViewHolder(binding.root) {

        fun bind(routine: Routine) {
            binding.txtRoutineName.text = routine.name
            binding.imgIcon.setImageResource(R.drawable.img_icon)

            binding.root.setOnClickListener { onClick(routine) }
        }
    }

    override fun onCreateViewHolder(parent: ViewGroup, viewType: Int): RoutineViewHolder {
        val binding = ItemCardSchedeBinding.inflate(
            LayoutInflater.from(parent.context), parent, false
        )
        return RoutineViewHolder(binding)
    }

    override fun onBindViewHolder(holder: RoutineViewHolder, position: Int) {
        holder.bind(items[position])
    }

    override fun getItemCount(): Int = items.size

    fun submitList(newItems: List<Routine>) {
        items = newItems
        notifyDataSetChanged()
    }
}
